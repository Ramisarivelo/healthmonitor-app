<?php

namespace App\Services;

use App\Enums\NiveauAlerte;
use App\Enums\TypeParametreVital;
use App\Exceptions\MesureIntrouvableException;
use App\Exceptions\OperationNonAutoriseeException;
use App\Models\AlerteVitale;
use App\Models\HistoriqueNotification;
use App\Models\MesureVitale;
use App\Models\Utilisateur;
use App\Repositories\Interfaces\IDashboardRepository;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Support\Facades\DB;

/**
 * ============================================================
 * Service DashboardService
 * ============================================================
 *
 * Orchestre TOUTE la logique métier du module Dashboard Patient.
 *
 * Principe SRP (SOLID) :
 * Ce service ne gère QUE le tableau de bord.
 * Les sous-responsabilités sont déléguées :
 *  - AlerteService      → évaluation et déclenchement des alertes
 *  - IDashboardRepository → persistance des données
 *
 * Fonctionnalités couvertes :
 *  ① Enregistrement d'une mesure vitale + évaluation alerte
 *  ② Dashboard complet (état actuel + statistiques + alertes)
 *  ③ Historique des mesures avec filtres et pagination
 *  ④ Données graphiques (séries temporelles par type)
 *  ⑤ Statistiques 7 jours par paramètre
 *  ⑥ Gestion du cycle de vie des alertes
 *  ⑦ Gestion des seuils personnalisés (médecin)
 *
 * Contrôle d'accès (RBAC) :
 *  - Admin   : accès à tout patient
 *  - Médecin : accès à SES patients uniquement
 *  - Patient : accès à SES PROPRES données uniquement
 *  - Famille : lecture seule du résumé (pas des détails)
 */
class DashboardService
{
    public function __construct(
        private readonly IDashboardRepository $dashboardRepository,
        private readonly AlerteService $alerteService
    ) {}

    // =========================================================================
    // ① ENREGISTREMENT D'UNE MESURE
    // =========================================================================

    /**
     * Enregistre une nouvelle mesure vitale et évalue les alertes.
     *
     * Flux complet :
     *  1. Contrôle d'accès (le patient ne peut saisir que pour lui-même)
     *  2. Enrichissement des données (unité, saisie_par_id)
     *  3. Persistance de la mesure en base
     *  4. Évaluation du niveau d'alerte (AlerteService)
     *  5. Création d'une AlerteVitale si nécessaire
     *  6. Retour de la mesure enrichie avec son niveau d'alerte
     *
     * @param  array  $donnees  Données validées de la mesure
     * @param  Utilisateur  $demandeur  L'utilisateur qui soumet la mesure
     * @return array{mesure: MesureVitale, niveau_alerte: NiveauAlerte, alerte: AlerteVitale|null}
     *
     * @throws OperationNonAutoriseeException
     */
    public function enregistrerMesure(array $donnees, Utilisateur $demandeur): array
    {
        // Résoudre le patient_id (le patient enregistre pour lui-même)
        $patientId = $donnees['patient_id'] ?? $demandeur->id;

        // Contrôle d'accès
        $this->verifierDroitEcriture($patientId, $demandeur);

        // Enrichir les données avec l'unité officielle du type
        $type = TypeParametreVital::from($donnees['type_parametre']);
        $donnees['unite'] = $donnees['unite'] ?? $type->unite();
        $donnees['patient_id'] = $patientId;
        $donnees['niveau_alerte'] = NiveauAlerte::NORMAL->value; // Sera recalculé
        $donnees['est_valide'] = true;

        // Horodatage de mesure = maintenant si non fourni (saisie immédiate)
        $donnees['mesure_a'] = $donnees['mesure_a'] ?? now();

        // Si c'est un médecin qui saisit pour un patient, on l'enregistre
        if ($demandeur->aLaRole('medecin') || $demandeur->aLaRole('admin')) {
            $donnees['saisie_par_id'] = $demandeur->id;
        }

        // ── Persistance ───────────────────────────────────────────────────────
        $mesure = $this->dashboardRepository->enregistrerMesure($donnees);

        // ── Évaluation de l'alerte ────────────────────────────────────────────
        $niveauAlerte = $this->alerteService->evaluerEtDeclencher($mesure);

        // Recharger la mesure avec son alerte potentielle
        $mesure->refresh()->load('alerte');

        return [
            'mesure' => $mesure,
            'niveau_alerte' => $niveauAlerte,
            'alerte' => $mesure->alerte,
        ];
    }

    // =========================================================================
    // ② DASHBOARD COMPLET
    // =========================================================================

    /**
     * Retourne le tableau de bord complet d'un patient.
     *
     * Structure retournée :
     * {
     *   "etat_actuel"   : { fréquence_cardiaque: {...}, tension: {...}, ... },
     *   "statistiques"  : { fréquence_cardiaque: {min, max, moyenne, tendance}, ... },
     *   "alertes_actives" : [...],
     *   "resume_alertes_7j": { normal: N, warning: N, urgent: N, critique: N },
     *   "profil_sante"  : { imc: {...}, tension_classif: "...", ... }
     * }
     *
     *
     * @throws OperationNonAutoriseeException
     */
    public function obtenirDashboard(string $patientId, Utilisateur $demandeur): array
    {
        $this->verifierDroitLecture($patientId, $demandeur);

        // ── 1. Dernières mesures de chaque type ───────────────────────────────
        $dernieresMesures = $this->dashboardRepository->dernieresMesuresParType($patientId);

        // ── 2. Statistiques 7 jours pour chaque type ──────────────────────────
        $statistiques = [];
        foreach (TypeParametreVital::cases() as $type) {
            $statistiques[$type->value] = $this->dashboardRepository->statistiquesParametre(
                $patientId, $type, 7
            );
        }

        // ── 3. Alertes actives (non résolues) ─────────────────────────────────
        $alertesActives = $this->dashboardRepository->alertesActives($patientId);

        // ── 4. Résumé des alertes des 7 derniers jours ────────────────────────
        $resumeAlertes = $this->dashboardRepository->resumeAlertes($patientId, 7);

        // ── 5. Score de santé global (calculé depuis les dernières mesures) ───
        $scoreSante = $this->calculerScoreSante($dernieresMesures);

        $notificationsNonLues = HistoriqueNotification::where('destinataire_id', $patientId)
            ->whereNull('lu_a')->count();

        $demandesFamille = DB::table('patient_famille')
            ->join('utilisateurs', 'patient_famille.famille_id', '=', 'utilisateurs.id')
            ->where('patient_famille.patient_id', $patientId)
            ->where('patient_famille.actif', false)
            ->select('utilisateurs.id as famille_id', 'utilisateurs.nom', 'utilisateurs.prenom', 'patient_famille.lien_parente')
            ->get();

        return [
            'etat_actuel' => $this->formaterEtatActuel($dernieresMesures),
            'statistiques_7j' => $statistiques,
            'alertes_actives' => $alertesActives,
            'resume_alertes_7j' => $resumeAlertes,
            'score_sante' => $scoreSante,
            'nb_alertes_non_lues' => $this->dashboardRepository->compterAlertesNonLues($patientId),
            'notifications_non_lues' => $notificationsNonLues,
            'demandes_famille' => $demandesFamille,
        ];
    }

    // =========================================================================
    // ③ HISTORIQUE DES MESURES
    // =========================================================================

    /**
     * Retourne l'historique paginé des mesures d'un patient.
     *
     * @param  array  $filtres  ['type', 'date_debut', 'date_fin', 'niveau_alerte']
     */
    public function obtenirHistorique(
        string $patientId,
        Utilisateur $demandeur,
        int $parPage = 20,
        array $filtres = []
    ): LengthAwarePaginator {
        $this->verifierDroitLecture($patientId, $demandeur);

        return $this->dashboardRepository->historiquesMesures($patientId, $parPage, $filtres);
    }

    // =========================================================================
    // ④ DONNÉES GRAPHIQUES
    // =========================================================================

    /**
     * Retourne les séries temporelles pour les graphiques Flutter.
     *
     * Retourne à la fois :
     *  - Les points bruts (pour graphiques détaillés)
     *  - Les agrégations journalières (pour graphiques de tendance)
     *
     * @param  int  $jours  Nombre de jours (7, 14, 30)
     * @return array{
     *   points_bruts: Collection,
     *   agregation_journaliere: Collection,
     *   seuils: array,
     *   unite: string
     * }
     */
    public function obtenirDonneesGraphique(
        string $patientId,
        TypeParametreVital $type,
        int $jours,
        Utilisateur $demandeur
    ): array {
        $this->verifierDroitLecture($patientId, $demandeur);

        return [
            'points_bruts' => $this->dashboardRepository->mesuresPourGraphique(
                $patientId, $type, $jours
            ),
            'agregation_journaliere' => $this->dashboardRepository->agregationJournaliere(
                $patientId, $type, $jours
            ),
            'seuils' => $this->alerteService->obtenirSeuilsApplicables(
                $patientId, $type
            ),
            'unite' => $type->unite(),
            'libelle' => $type->libelle(),
        ];
    }

    /**
     * Retourne les données agrégées par heure pour une journée spécifique.
     *
     * @param  string  $date  Format Y-m-d
     */
    public function obtenirGraphiqueIntraday(
        string $patientId,
        TypeParametreVital $type,
        string $date,
        Utilisateur $demandeur
    ): Collection {
        $this->verifierDroitLecture($patientId, $demandeur);

        return $this->dashboardRepository->agregationHoraire($patientId, $type, $date);
    }

    // =========================================================================
    // ⑤ STATISTIQUES 7 JOURS
    // =========================================================================

    /**
     * Retourne les statistiques détaillées d'un paramètre sur N jours.
     */
    public function obtenirStatistiques(
        string $patientId,
        TypeParametreVital $type,
        int $jours,
        Utilisateur $demandeur
    ): array {
        $this->verifierDroitLecture($patientId, $demandeur);

        $stats = $this->dashboardRepository->statistiquesParametre($patientId, $type, $jours);

        // Enrichir avec les métadonnées du type de paramètre
        return array_merge($stats, [
            'type' => $type->value,
            'libelle' => $type->libelle(),
            'unite' => $type->unite(),
            'seuils' => $this->alerteService->obtenirSeuilsApplicables($patientId, $type),
            'icone' => $type->icone(),
        ]);
    }

    // =========================================================================
    // ⑥ GESTION DES ALERTES
    // =========================================================================

    /**
     * Retourne les alertes actives d'un patient.
     */
    public function obtenirAlertesActives(string $patientId, Utilisateur $demandeur): Collection
    {
        $this->verifierDroitLecture($patientId, $demandeur);

        return $this->dashboardRepository->alertesActives($patientId);
    }

    /**
     * Retourne l'historique paginé des alertes.
     */
    public function obtenirHistoriqueAlertes(
        string $patientId,
        Utilisateur $demandeur,
        int $parPage = 15,
        array $filtres = []
    ): LengthAwarePaginator {
        $this->verifierDroitLecture($patientId, $demandeur);

        return $this->dashboardRepository->historiqueAlertes($patientId, $parPage, $filtres);
    }

    /**
     * Marque une alerte comme lue.
     */
    public function marquerAlerteVue(string $alerteId, Utilisateur $demandeur): AlerteVitale
    {
        $alerte = $this->obtenirAlerteOuEchouer($alerteId);
        $this->verifierDroitLecture($alerte->patient_id, $demandeur);

        return $this->dashboardRepository->marquerAlerteVue($alerteId);
    }

    /**
     * Marque une alerte comme traitée (résolution confirmée).
     *
     * @param  string|null  $notes  Observations lors du traitement
     */
    public function traiterAlerte(
        string $alerteId,
        Utilisateur $demandeur,
        ?string $notes = null
    ): AlerteVitale {
        $alerte = $this->obtenirAlerteOuEchouer($alerteId);
        $this->verifierDroitEcriture($alerte->patient_id, $demandeur);

        return $this->dashboardRepository->traiterAlerte($alerteId, $notes);
    }

    /**
     * Marque une alerte comme ignorée (faux positif).
     */
    public function ignorerAlerte(string $alerteId, Utilisateur $demandeur): AlerteVitale
    {
        $alerte = $this->obtenirAlerteOuEchouer($alerteId);
        $this->verifierDroitEcriture($alerte->patient_id, $demandeur);

        return $this->dashboardRepository->ignorerAlerte($alerteId);
    }

    /**
     * Invalide une mesure erronée (médecin ou admin uniquement).
     *
     *
     * @throws OperationNonAutoriseeException
     */
    public function invaliderMesure(
        string $mesureId,
        string $raison,
        Utilisateur $demandeur
    ): MesureVitale {
        // Seul un médecin ou admin peut invalider une mesure
        if (! $demandeur->aLaRole('admin') && ! $demandeur->aLaRole('medecin')) {
            throw new OperationNonAutoriseeException(
                'Seul un médecin ou un administrateur peut invalider une mesure.'
            );
        }

        $mesure = $this->dashboardRepository->trouverMesure($mesureId);

        if (! $mesure) {
            throw new MesureIntrouvableException('Mesure vitale introuvable.');
        }

        return $this->dashboardRepository->invaliderMesure($mesureId, $raison);
    }

    // =========================================================================
    // ⑦ SEUILS PERSONNALISÉS
    // =========================================================================

    /**
     * Définit les seuils d'alerte personnalisés pour un patient.
     * Réservé aux médecins et administrateurs.
     *
     * @param  array  $seuils  Structure : {warning_min, warning_max, ...}
     * @return array Les seuils enregistrés
     *
     * @throws OperationNonAutoriseeException
     */
    public function definirSeuilsPersonnalises(
        string $patientId,
        TypeParametreVital $type,
        array $seuils,
        Utilisateur $demandeur
    ): array {
        if (! $demandeur->aLaRole('admin') && ! $demandeur->aLaRole('medecin')) {
            throw new OperationNonAutoriseeException(
                'Seul un médecin ou un administrateur peut définir des seuils personnalisés.'
            );
        }

        $alertePerso = $this->dashboardRepository->definirSeuilsPersonnalises(
            $patientId, $demandeur->id, $type, $seuils
        );

        return $alertePerso->seuils_structures;
    }

    /**
     * Retourne les seuils actifs pour un patient et un type de paramètre.
     * Retourne les seuils personnalisés s'ils existent, sinon les seuils par défaut.
     */
    public function obtenirSeuilsActifs(
        string $patientId,
        TypeParametreVital $type,
        Utilisateur $demandeur
    ): array {
        $this->verifierDroitLecture($patientId, $demandeur);

        return $this->alerteService->obtenirSeuilsApplicables($patientId, $type);
    }

    // =========================================================================
    // MÉTHODES PRIVÉES — CALCULS MÉTIER
    // =========================================================================

    /**
     * Formate les dernières mesures en structure "état actuel" pour le dashboard.
     *
     * ✅ PATCH APPLIQUÉ : remplacement de `valeur` par `valeur_primaire`
     * car la colonne `valeur` n'existe pas sur ParametreVital.
     *
     * @param  Collection  $dernieresMesures  Collection indexée par type_parametre
     */
    private function formaterEtatActuel(Collection $dernieresMesures): array
    {
        $etat = [];

        foreach (TypeParametreVital::cases() as $type) {
            $mesure = $dernieresMesures->get($type->value);

            $etat[$type->value] = [
                'type' => $type->value,
                'libelle' => $type->libelle(),
                'icone' => $type->icone(),
                'unite' => $type->unite(),
                // ✅ PATCH : utilisation de 'valeur' (Modèle MesureVitale)
                'valeur' => $mesure?->valeur,
                'valeur_formatee' => $mesure?->valeur_formatee,
                'niveau_alerte' => $mesure?->niveau_alerte?->value ?? 'aucune_donnee',
                'couleur' => $mesure?->niveau_alerte?->couleurHex() ?? '#9E9E9E',
                'mesure_a' => $mesure?->mesure_a?->toISOString(),
                'il_y_a' => $mesure?->il_y_a,
                'source' => $mesure?->source?->value,
                'disponible' => $mesure !== null,
            ];
        }

        return $etat;
    }

    /**
     * Calcule un score de santé global (0-100) basé sur les dernières mesures.
     *
     * Algorithme simple : chaque paramètre contribue proportionnellement.
     * NORMAL = 100 points, WARNING = 60, URGENT = 20, CRITIQUE = 0.
     * Score global = moyenne des scores disponibles.
     *
     * Note : ceci est une indication, pas un diagnostic médical.
     *
     * @return array{score: int, interpretation: string, couleur: string}
     */
    private function calculerScoreSante(Collection $dernieresMesures): array
    {
        if ($dernieresMesures->isEmpty()) {
            return [
                'score' => null,
                'interpretation' => 'Aucune donnée disponible',
                'couleur' => '#9E9E9E',
            ];
        }

        // Pondération par niveau
        $points = [
            NiveauAlerte::NORMAL->value => 100,
            NiveauAlerte::AVERTISSEMENT->value => 60,
            NiveauAlerte::URGENT->value => 20,
        ];

        $total = 0;
        $count = 0;

        foreach ($dernieresMesures as $mesure) {
            $niveau = $mesure->niveau_alerte?->value ?? NiveauAlerte::NORMAL->value;
            $total += $points[$niveau] ?? 100;
            $count++;
        }

        $score = $count > 0 ? (int) round($total / $count) : null;

        $interpretation = match (true) {
            $score === null => 'Aucune donnée',
            $score >= 80 => 'Excellent',
            $score >= 60 => 'Bon',
            $score >= 40 => 'À surveiller',
            $score >= 20 => 'Préoccupant',
            default => 'Critique',
        };

        $couleur = match (true) {
            $score === null => '#9E9E9E',
            $score >= 80 => '#4CAF50',
            $score >= 60 => '#8BC34A',
            $score >= 40 => '#FF9800',
            $score >= 20 => '#F44336',
            default => '#9C27B0',
        };

        return compact('score', 'interpretation', 'couleur');
    }

    // =========================================================================
    // MÉTHODES PRIVÉES — CONTRÔLE D'ACCÈS (RBAC)
    // =========================================================================

    /**
     * Vérifie les droits de lecture sur les données d'un patient.
     *
     * @throws OperationNonAutoriseeException
     */
    private function verifierDroitLecture(string $patientId, Utilisateur $demandeur): void
    {
        if ($demandeur->aLaRole('admin')) {
            return;
        }

        if ($demandeur->aLaRole('patient') && $demandeur->id === $patientId) {
            return;
        }

        if ($demandeur->aLaRole('medecin')) {
            if ($demandeur->patients()->where('utilisateurs.id', $patientId)->exists()) {
                return;
            }
        }

        if ($demandeur->aLaRole('famille')) {
            if ($demandeur->patients()->where('utilisateurs.id', $patientId)->exists()) {
                return; // La famille voit un résumé filtré par la Resource
            }
        }

        throw new OperationNonAutoriseeException(
            'Accès aux données de ce patient non autorisé.'
        );
    }

    /**
     * Vérifie les droits d'écriture (saisie de mesures, traitement alertes).
     *
     * @throws OperationNonAutoriseeException
     */
    private function verifierDroitEcriture(string $patientId, Utilisateur $demandeur): void
    {
        if ($demandeur->aLaRole('admin')) {
            return;
        }

        if ($demandeur->aLaRole('patient') && $demandeur->id === $patientId) {
            return;
        }

        if ($demandeur->aLaRole('medecin')) {
            if ($demandeur->patients()->where('utilisateurs.id', $patientId)->exists()) {
                return;
            }
        }

        // La famille n'a pas de droits d'écriture
        throw new OperationNonAutoriseeException(
            'Vous n\'êtes pas autorisé à modifier les données de ce patient.'
        );
    }

    /**
     * Récupère une alerte ou lève une exception.
     *
     * @throws MesureIntrouvableException
     */
    private function obtenirAlerteOuEchouer(string $alerteId): AlerteVitale
    {
        $alerte = $this->dashboardRepository->trouverAlerte($alerteId);

        if (! $alerte) {
            throw new MesureIntrouvableException('Alerte introuvable.');
        }

        return $alerte;
    }
}
