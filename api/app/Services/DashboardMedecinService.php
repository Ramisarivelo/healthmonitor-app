<?php

namespace App\Services;

use App\Enums\RoleUtilisateur;
use App\Enums\TypeParametreVital;
use App\Exceptions\OperationNonAutoriseeException;
use App\Models\SeuilAlertePersonnalise;
use App\Models\Utilisateur;
use App\Repositories\Interfaces\IMedecinRepository;
use App\Repositories\Interfaces\IParametreVitalRepository;
use App\Repositories\Interfaces\ISeuilAlerteRepository;
use Carbon\Carbon;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Collection;

/**
 * ============================================================
 * Service DashboardMedecinService — Module H
 * ============================================================
 *
 * Orchestrateur principal du tableau de bord médecin.
 * Coordonne les repositories et sous-services pour couvrir
 * l'ensemble des fonctionnalités du module H :
 *
 *   1. liste patients          → listerPatients()
 *   2. recherche patient       → rechercherPatients()
 *   3. voir détail             → obtenirDetailPatient()
 *   4. ajuster seuils          → ajusterSeuils() / reinitialiserSeuils()
 *   5. statistiques globales   → obtenirStatistiquesGlobales()
 *   6. rapport patient         → genererRapportPatient()
 *   7. comparaison tendances   → comparerTendancesPatients()
 *
 * Architecture Clean Architecture — Use Case Layer :
 *   Chaque méthode correspond à un cas d'utilisation identifié
 *   dans le diagramme de cas d'utilisation du rapport HealthMonitor.
 *
 * Principe SOLID — SRP :
 *   Ce service ne connaît pas HTTP, ni Eloquent directement.
 *   Il orchestre des abstractions (interfaces) uniquement.
 *
 * Principe SOLID — D (Dependency Inversion) :
 *   Toutes les dépendances sont des interfaces injectées
 *   via le constructeur (injection par le conteneur IoC de Laravel).
 * ============================================================
 */
class DashboardMedecinService
{
    public function __construct(
        private readonly IMedecinRepository $medecinRepository,
        private readonly IParametreVitalRepository $parametreVitalRepository,
        private readonly ISeuilAlerteRepository $seuilAlerteRepository, // ✅ Nom corrigé
        private readonly TendanceService $tendanceService,
        private readonly MoteurAlerteService $moteurAlerteService,
    ) {}

    // ─────────────────────────────────────────────────────────────────────
    // CAS D'UTILISATION 1 : Liste des patients
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Retourne la liste paginée des patients affectés au médecin.
     *
     * Enrichissement de chaque patient :
     *   - Nombre d'alertes actives (badge rouge/orange Flutter)
     *   - Profil médical résumé
     *   - Statut de surveillance (stable / alerte / urgence)
     *
     * Tri automatique : patients en urgence → patients en alerte → stables.
     *
     * @param  Utilisateur  $medecin  Le médecin connecté
     * @param  array  $filtres  Filtres et critères de tri
     * @param  int  $parPage  Pagination (défaut : 15)
     */
    public function listerPatients(
        Utilisateur $medecin,
        array $filtres = [],
        int $parPage = 15
    ): LengthAwarePaginator {

        $this->verifierRoleMedecin($medecin);

        return $this->medecinRepository->listerPatients(
            $medecin->id,
            $filtres,
            $parPage
        );
    }

    // ─────────────────────────────────────────────────────────────────────
    // CAS D'UTILISATION 2 : Recherche de patient
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Recherche un patient dans la patientèle du médecin.
     * La recherche porte sur le nom, prénom et email.
     *
     * Cas d'usage Flutter :
     *   - Champ de recherche avec autocomplétion (debounce 300ms côté Flutter)
     *   - Le médecin tape "Rako" → retourne tous les patients correspondants
     *
     * @param  Utilisateur  $medecin  Le médecin connecté
     * @param  string  $termeRecherche  Terme de recherche (min. 2 caractères)
     */
    public function rechercherPatients(
        Utilisateur $medecin,
        string $termeRecherche,
        int $parPage = 10
    ): LengthAwarePaginator {

        $this->verifierRoleMedecin($medecin);

        // Le terme de recherche est transmis comme filtre au repository
        return $this->medecinRepository->listerPatients(
            $medecin->id,
            ['recherche' => $termeRecherche],
            $parPage
        );
    }

    // ─────────────────────────────────────────────────────────────────────
    // CAS D'UTILISATION 3 : Détail complet d'un patient
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Retourne le détail clinique complet d'un patient pour le médecin.
     *
     * Compose un objet riche contenant :
     *   a) Informations personnelles et profil médical
     *   b) Snapshot des dernières mesures vitales (toutes constantes)
     *   c) Statistiques sur les 30 derniers jours (par paramètre)
     *   d) Alertes actives (triées par criticité)
     *   e) Seuils d'alerte configurés
     *   f) Historique des mesures pour les graphiques (7 jours)
     *
     * @param  Utilisateur  $medecin  Le médecin connecté
     * @param  string  $patientId  UUID du patient à consulter
     *
     * @throws OperationNonAutoriseeException Si le patient n'est pas affecté au médecin
     */
    public function obtenirDetailPatient(Utilisateur $medecin, string $patientId): array
    {
        $this->verifierRoleMedecin($medecin);

        // Vérification d'accès : le patient doit être affecté à CE médecin
        $patient = $this->medecinRepository->trouverPatient($medecin->id, $patientId);

        if (! $patient) {
            throw new OperationNonAutoriseeException(
                'Ce patient ne fait pas partie de votre patientèle ou n\'existe pas.'
            );
        }

        // ── a) Snapshot des dernières valeurs de chaque paramètre ─────────
        $dernieresMesures = $this->parametreVitalRepository
            ->dernieresMesuresParType($patientId);

        // ── b) Statistiques sur 30 jours par paramètre ────────────────────
        $debut30j = Carbon::now()->subDays(29)->startOfDay();
        $fin30j = Carbon::now()->endOfDay();

        $statistiquesParType = [];
        foreach (TypeParametreVital::cases() as $type) {
            $stats = $this->tendanceService->calculerStatistiques(
                $patientId, $type, $debut30j, $fin30j
            );
            if ($stats['nb_mesures'] > 0) {
                $statistiquesParType[$type->value] = $stats;
            }
        }

        // ── c) Données graphiques 7 jours pour chaque paramètre ───────────
        $debut7j = Carbon::now()->subDays(6)->startOfDay();

        $graphiquesParType = [];
        foreach (TypeParametreVital::cases() as $type) {
            $donnees = $this->tendanceService->donneesGraphique(
                $patientId, $type, $debut7j, Carbon::now()->endOfDay()
            );
            if (! empty($donnees['series_primaire'])) {
                $graphiquesParType[$type->value] = $donnees;
            }
        }

        // ── d) Seuils configurés ──────────────────────────────────────────
        $seuilsConfigures = $this->seuilAlerteRepository->tousLesSeuils($patientId);

        // ── e) Résumé quotidien ───────────────────────────────────────────
        $resumeJour = $this->tendanceService->resumeJournalier($patientId);

        return [
            'patient' => $patient,
            'alertes_actives' => $patient->alertes,
            'dernieres_mesures' => $dernieresMesures,
            'statistiques_30j' => $statistiquesParType,
            'graphiques_7j' => $graphiquesParType,
            'seuils_configures' => $seuilsConfigures,
            'resume_journalier' => $resumeJour,
            'compteurs_alertes' => [
                'urgences' => $patient->nb_urgences_actives ?? 0,
                'total_actives' => $patient->nb_alertes_actives ?? 0,
            ],
            'date_generation' => now()->toIso8601String(),
        ];
    }

    // ─────────────────────────────────────────────────────────────────────
    // CAS D'UTILISATION 4A : Ajuster les seuils d'alerte d'un patient
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Configure ou met à jour les seuils d'alerte personnalisés pour un patient.
     *
     * Le médecin peut adapter les seuils selon les antécédents
     * et particularités de chaque patient :
     *   Ex: Un sportif de haut niveau aura une FC repos de 45 bpm
     *       (normale pour lui, urgence selon les valeurs par défaut).
     *
     * Architecture :
     *   updateOrCreate garantit l'unicité par (patient, type)
     *   → on ne peut pas avoir deux seuils pour le même paramètre.
     *
     * @param  Utilisateur  $medecin  Le médecin qui configure
     * @param  string  $patientId  UUID du patient concerné
     * @param  array  $donnees  Seuils validés par le FormRequest
     *
     * @throws OperationNonAutoriseeException Si le patient n'est pas affecté au médecin
     */
    public function ajusterSeuils(
        Utilisateur $medecin,
        string $patientId,
        array $donnees
    ): SeuilAlertePersonnalise {

        $this->verifierRoleMedecin($medecin);
        $this->verifierAccesPatient($medecin->id, $patientId);

        // Ajout des identifiants de traçabilité
        $donnees['patient_id'] = $patientId;
        $donnees['medecin_id'] = $medecin->id; // Traçabilité : qui a configuré

        return $this->seuilAlerteRepository->creerOuMettreAJour($patientId, $donnees);
    }

    // ─────────────────────────────────────────────────────────────────────
    // CAS D'UTILISATION 4B : Réinitialiser les seuils
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Réinitialise les seuils d'un paramètre aux valeurs physiologiques.
     *
     * Cas d'usage : le médecin avait configuré des seuils spécifiques
     * mais souhaite revenir aux valeurs standard (post-guérison, etc.).
     *
     * @param  Utilisateur  $medecin  Le médecin qui réinitialise
     * @param  string  $patientId  UUID du patient
     * @param  string  $typeStr  Valeur de TypeParametreVital
     *
     * @throws OperationNonAutoriseeException
     */
    public function reinitialiserSeuils(
        Utilisateur $medecin,
        string $patientId,
        string $typeStr
    ): bool {

        $this->verifierRoleMedecin($medecin);
        $this->verifierAccesPatient($medecin->id, $patientId);

        $type = TypeParametreVital::from($typeStr);

        return $this->seuilAlerteRepository->supprimer($patientId, $type);
    }

    /**
     * Retourne tous les seuils configurés pour un patient.
     * Affichage dans le formulaire d'ajustement côté Flutter.
     *
     *
     * @throws OperationNonAutoriseeException
     */
    public function obtenirSeuilsPatient(Utilisateur $medecin, string $patientId): Collection
    {
        $this->verifierRoleMedecin($medecin);
        $this->verifierAccesPatient($medecin->id, $patientId);

        // ✅ CORRECTION BUG-B02 : $this->seuilAlerteRepository (et non seuilAlarteRepository)
        return $this->seuilAlerteRepository->tousLesSeuils($patientId);
    }

    // ─────────────────────────────────────────────────────────────────────
    // CAS D'UTILISATION 5 : Statistiques globales du médecin
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Retourne les statistiques globales de la patientèle du médecin.
     *
     * Contenu :
     *   - Indicateurs clés (total patients, urgences actives, observance)
     *   - Patients avec urgences actives (liste courte pour action rapide)
     *   - Distribution des alertes par niveau sur le mois courant
     *
     * @param  Utilisateur  $medecin  Le médecin connecté
     */
    public function obtenirStatistiquesGlobales(Utilisateur $medecin): array
    {
        $this->verifierRoleMedecin($medecin);

        // Statistiques agrégées calculées par le repository
        $stats = $this->medecinRepository->statistiquesGlobales($medecin->id);

        // Liste des patients en urgence (pour le panneau d'action rapide)
        $urgences = $this->medecinRepository->patientsAvecUrgenceActive($medecin->id);

        return [
            'indicateurs' => $stats,
            'patients_en_urgence' => $urgences,
            'nb_patients_en_urgence' => $urgences->count(),
            'date_calcul' => now()->toIso8601String(),
        ];
    }

    // ─────────────────────────────────────────────────────────────────────
    // CAS D'UTILISATION 6 : Rapport mensuel patient
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Génère le rapport clinique mensuel complet d'un patient.
     *
     * Le rapport contient :
     *   - Résumé du profil médical
     *   - Toutes les mesures vitales du mois (groupées par type)
     *   - Statistiques par paramètre (min, max, moyenne, tendance)
     *   - Liste complète des alertes du mois
     *   - Taux d'observance (% de jours avec mesure)
     *   - Seuils configurés au moment du rapport
     *
     * Ce rapport peut ensuite être mis en forme en PDF par un
     * service dédié (ex: PdfRapportService utilisant Dompdf/Snappy).
     *
     * @param  Utilisateur  $medecin  Le médecin demandeur
     * @param  string  $patientId  UUID du patient
     * @param  int  $mois  Mois cible (1-12)
     * @param  int  $annee  Année cible
     * @return array Données structurées du rapport
     *
     * @throws OperationNonAutoriseeException Si accès non autorisé
     * @throws \InvalidArgumentException Si mois/année invalides
     */
    public function genererRapportPatient(
        Utilisateur $medecin,
        string $patientId,
        int $mois,
        int $annee
    ): array {

        $this->verifierRoleMedecin($medecin);
        $this->verifierAccesPatient($medecin->id, $patientId);

        // Validation de la période (pas de futur)
        $this->validerPeriodeRapport($mois, $annee);

        // Données brutes du repository
        $donnees = $this->medecinRepository->donneesRapportMensuel(
            $medecin->id,
            $patientId,
            $mois,
            $annee
        );

        if (empty($donnees)) {
            throw new OperationNonAutoriseeException(
                'Patient introuvable ou non affecté à votre patientèle.'
            );
        }

        // Enrichissement : seuils configurés au moment du rapport
        $donnees['seuils_configures'] = $this->seuilAlerteRepository
            ->tousLesSeuils($patientId)
            ->map(fn ($s) => [
                'type' => $s->type->libelle(),
                'unite' => $s->type->unite(),
                'plage_normale' => [
                    'min' => $s->min_normal_primaire,
                    'max' => $s->max_normal_primaire,
                ],
                'plage_urgence_basse' => $s->min_urgence_primaire,
                'plage_urgence_haute' => $s->max_urgence_primaire,
                'configure_par' => $s->medecin?->nom_complet ?? 'Système',
            ])->all();

        // Enrichissement : médecin rédacteur du rapport
        $donnees['medecin'] = [
            'id' => $medecin->id,
            'nom_complet' => $medecin->nom_complet,
            'email' => $medecin->email,
        ];

        return $donnees;
    }

    // ─────────────────────────────────────────────────────────────────────
    // CAS D'UTILISATION 7 : Comparaison de tendances entre patients
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Retourne les tendances hebdomadaires pour plusieurs patients.
     * Permet au médecin de comparer l'évolution de ses patients.
     *
     * @param  array  $patientIds  Liste d'UUIDs de patients à comparer
     * @param  string  $typeStr  TypeParametreVital à comparer
     * @return array Keyed by patient_id
     *
     * @throws OperationNonAutoriseeException Si un patient n'est pas affecté
     */
    public function comparerTendancesPatients(
        Utilisateur $medecin,
        array $patientIds,
        string $typeStr
    ): array {

        $this->verifierRoleMedecin($medecin);

        $type = TypeParametreVital::from($typeStr);
        $debut = Carbon::now()->subDays(6)->startOfDay();
        $fin = Carbon::now()->endOfDay();
        $resultats = [];

        foreach ($patientIds as $patientId) {
            // Vérification individuelle que chaque patient est affecté
            if (! $this->medecinRepository->estPatientDuMedecin($medecin->id, $patientId)) {
                continue; // On ignore silencieusement les patients non autorisés
            }

            $resultats[$patientId] = $this->tendanceService->calculerStatistiques(
                $patientId, $type, $debut, $fin
            );
        }

        return [
            'type' => $type->libelle(),
            'unite' => $type->unite(),
            'periode' => [
                'debut' => $debut->toDateString(),
                'fin' => $fin->toDateString(),
            ],
            'comparaison' => $resultats,
        ];
    }

    // ─────────────────────────────────────────────────────────────────────
    // MÉTHODES PRIVÉES — Garde-fous et validation
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Vérifie que l'utilisateur est bien un médecin (ou admin).
     * Lève une exception si ce n'est pas le cas.
     *
     * @throws OperationNonAutoriseeException
     */
    private function verifierRoleMedecin(Utilisateur $utilisateur): void
    {
        if (! $utilisateur->aLaRole(RoleUtilisateur::MEDECIN)
            && ! $utilisateur->aLaRole(RoleUtilisateur::ADMIN)) {
            throw new OperationNonAutoriseeException(
                'Seuls les médecins et les administrateurs ont accès au tableau de bord médecin.'
            );
        }
    }

    /**
     * Vérifie que le patient est bien affecté au médecin.
     *
     * @throws OperationNonAutoriseeException
     */
    private function verifierAccesPatient(string $medecinId, string $patientId): void
    {
        if (! $this->medecinRepository->estPatientDuMedecin($medecinId, $patientId)) {
            throw new OperationNonAutoriseeException(
                'Ce patient ne fait pas partie de votre patientèle.'
            );
        }
    }

    /**
     * Valide que la période du rapport est dans le passé ou le mois courant.
     *
     * @throws \InvalidArgumentException
     */
    private function validerPeriodeRapport(int $mois, int $annee): void
    {
        if ($mois < 1 || $mois > 12) {
            throw new \InvalidArgumentException('Le mois doit être entre 1 et 12.');
        }

        $debutPeriode = Carbon::createFromDate($annee, $mois, 1)->startOfMonth();

        if ($debutPeriode->isFuture()) {
            throw new \InvalidArgumentException(
                'Impossible de générer un rapport pour une période future.'
            );
        }
    }
}
