<?php

namespace App\Services;

use App\Enums\NiveauAlerte;
use App\Enums\RoleUtilisateur;
use App\Enums\SourceMesure;
use App\Enums\TypeParametreVital;
use App\Exceptions\OperationNonAutoriseeException;
use App\Models\Alerte;
use App\Models\MesureVitale;
use App\Models\SeuilAlertePersonnalise;
use App\Models\Utilisateur;
use App\Repositories\Interfaces\IParametreVitalRepository;
use App\Repositories\Interfaces\ISeuilAlerteRepository;
use Carbon\Carbon;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Database\Eloquent\ModelNotFoundException;

/**
 * ============================================================
 * Service ParametreVitalService
 * ============================================================
 *
 * Orchestrateur principal du module Paramètres Vitaux.
 * Coordonne les interactions entre les différents sous-services
 * et repositories pour réaliser les cas d'utilisation métier.
 *
 * Principe Clean Architecture — Use Cases :
 *   Chaque méthode publique correspond à un cas d'utilisation
 *   identifié dans le diagramme de cas d'utilisation du rapport :
 *   - Enregistrer paramètres  → enregistrerMesure()
 *   - Voir historique         → obtenirHistorique()
 *   - Voir dashboard          → obtenirDashboard()
 *
 * Orchestration :
 *   1. ParametreVitalRepository → persistance des mesures
 *   2. MoteurAlerteService      → calcul du niveau d'alerte
 *   3. TendanceService          → statistiques et tendances
 *   4. SeuilAlerteRepository    → seuils personnalisés
 *
 * Ce service NE connaît PAS Laravel HTTP. Il reçoit des tableaux
 * PHP simples et retourne des modèles ou tableaux PHP simples.
 * ============================================================
 */
class ParametreVitalService
{
    public function __construct(
        private readonly IParametreVitalRepository $parametreVitalRepository,
        private readonly ISeuilAlerteRepository $seuilAlerteRepository,
        private readonly MoteurAlerteService $moteurAlerte,
        private readonly TendanceService $tendanceService,
    ) {}

    // ─────────────────────────────────────────────────────────────────────
    // CAS D'UTILISATION 1 : Enregistrement d'une mesure
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Enregistre une nouvelle mesure de paramètre vital pour un patient.
     *
     * Pipeline d'exécution :
     *   1. Validation métier (complément à la validation HTTP)
     *   2. Récupération de l'unité depuis l'enum
     *   3. Évaluation du niveau d'alerte par le MoteurAlerteService
     *   4. Persistance de la mesure
     *   5. Création de l'entité Alerte si nécessaire
     *   6. Retour de la mesure enrichie
     *
     * @param  string  $patientId  UUID du patient
     * @param  array  $donnees  Données validées par le FormRequest
     * @return array ['mesure' => ParametreVital, 'alerte' => ?Alerte, 'niveau' => NiveauAlerte]
     */
    public function enregistrerMesure(string $patientId, array $donnees): array
    {
        $type = TypeParametreVital::from($donnees['type']);

        // Détermination de l'horodatage de la mesure
        // Le patient peut saisir l'heure réelle (ex: mesure prise à 8h mais saisie à 9h)
        $mesureA = isset($donnees['mesure_a'])
            ? Carbon::parse($donnees['mesure_a'])
            : now();

        // Validation métier : on ne peut pas enregistrer une mesure dans le futur
        if ($mesureA->isFuture()) {
            throw new \InvalidArgumentException(
                'L\'horodatage de la mesure ne peut pas être dans le futur.'
            );
        }

        // Validation métier : pas de valeur secondaire pour un type mono-valeur
        if (! $type->estBiValeur() && isset($donnees['valeur_secondaire'])) {
            // Avertissement silencieux : on ignore simplement la valeur secondaire
            unset($donnees['valeur_secondaire']);
        }

        $valeurSecondaire = $donnees['valeur_secondaire'] ?? null;

        // ── Étape centrale : Évaluation par le moteur d'alertes ──────────
        $niveau = $this->moteurAlerte->evaluer(
            patientId: $patientId,
            type: $type,
            valeurPrimaire: (float) $donnees['valeur_primaire'],
            valeurSecondaire: $valeurSecondaire !== null ? (float) $valeurSecondaire : null,
        );

        // ── Persistance de la mesure ──────────────────────────────────────
        $metadata = [];
        if ($valeurSecondaire !== null) {
            $metadata['valeur_secondaire'] = (float) $valeurSecondaire;
        }

        $mesure = $this->parametreVitalRepository->creer([
            'patient_id' => $patientId,
            'type_parametre' => $type->value,
            'valeur' => (float) $donnees['valeur_primaire'],
            'unite' => $type->unite(),
            'niveau_alerte' => $niveau->value,
            'source' => $donnees['source'] ?? SourceMesure::SAISIE_MANUELLE->value,
            'notes' => $donnees['notes'] ?? null,
            'mesure_a' => $mesureA,
            'metadata' => empty($metadata) ? null : $metadata,
        ]);

        // ── Création de l'alerte si nécessaire ───────────────────────────
        $alerte = null;
        if ($niveau->declencheNotification()) {
            $alerte = $this->creerAlerte($mesure, $niveau, $type, $donnees);
        }

        return [
            'mesure' => $mesure->load(['alerte']),
            'alerte' => $alerte,
            'niveau' => $niveau,
        ];
    }

    // ─────────────────────────────────────────────────────────────────────
    // CAS D'UTILISATION 2 : Consultation de l'historique
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Retourne l'historique paginé des mesures d'un patient.
     * Avec filtres optionnels : type, date, niveau d'alerte, source.
     */
    public function obtenirHistorique(
        string $patientId,
        array $filtres = [],
        int $parPage = 20
    ): LengthAwarePaginator {

        // Résolution du filtre de type (string → enum)
        $type = isset($filtres['type'])
            ? TypeParametreVital::from($filtres['type'])
            : null;

        return $this->parametreVitalRepository->historique(
            $patientId, $type, $parPage, $filtres
        );
    }

    // ─────────────────────────────────────────────────────────────────────
    // CAS D'UTILISATION 3 : Dashboard patient
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Construit le tableau de bord complet du patient.
     *
     * Contient :
     *   - Dernières valeurs de chaque paramètre (snapshot actuel)
     *   - Résumé statistique du jour
     *   - Nombre de mesures prises aujourd'hui
     */
    public function obtenirDashboard(string $patientId): array
    {
        // Snapshot : dernière valeur par type de paramètre
        $dernieresMesures = $this->parametreVitalRepository
            ->dernieresMesuresParType($patientId);

        // Résumé journalier avec statistiques
        $resumeJour = $this->tendanceService->resumeJournalier($patientId);

        // Nombre total de mesures aujourd'hui
        $nbMesuresAujourdhui = $this->parametreVitalRepository
            ->compterMesuresAujourdhui($patientId);

        return [
            'dernieres_mesures' => $dernieresMesures,
            'resume_journalier' => $resumeJour,
            'nb_mesures_aujourd_hui' => $nbMesuresAujourdhui,
            'date' => now()->toDateString(),
            'heure' => now()->format('H:i'),
        ];
    }

    // ─────────────────────────────────────────────────────────────────────
    // CAS D'UTILISATION 4 : Statistiques et tendances
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Retourne les statistiques complètes pour un type de paramètre
     * sur une période donnée (défaut : 7 derniers jours).
     *
     * @param  string  $typeStr  Valeur string du TypeParametreVital
     * @param  string|null  $dateDebut  Format Y-m-d
     * @param  string|null  $dateFin  Format Y-m-d
     */
    public function obtenirStatistiques(
        string $patientId,
        string $typeStr,
        ?string $dateDebut = null,
        ?string $dateFin = null
    ): array {

        $type = TypeParametreVital::from($typeStr);
        $debut = $dateDebut ? Carbon::parse($dateDebut)->startOfDay() : Carbon::now()->subDays(6)->startOfDay();
        $fin = $dateFin ? Carbon::parse($dateFin)->endOfDay() : Carbon::now()->endOfDay();

        return $this->tendanceService->calculerStatistiques($patientId, $type, $debut, $fin);
    }

    /**
     * Retourne les données formatées pour les graphiques Flutter (fl_chart).
     */
    public function obtenirDonneesGraphique(
        string $patientId,
        string $typeStr,
        ?string $dateDebut = null,
        ?string $dateFin = null
    ): array {

        $type = TypeParametreVital::from($typeStr);
        $debut = $dateDebut ? Carbon::parse($dateDebut)->startOfDay() : Carbon::now()->subDays(6)->startOfDay();
        $fin = $dateFin ? Carbon::parse($dateFin)->endOfDay() : Carbon::now()->endOfDay();

        return $this->tendanceService->donneesGraphique($patientId, $type, $debut, $fin);
    }

    /**
     * Retourne le résumé hebdomadaire (7 derniers jours, jour par jour).
     */
    public function obtenirResumeHebdomadaire(string $patientId, string $typeStr): array
    {
        $type = TypeParametreVital::from($typeStr);

        return $this->tendanceService->resumeHebdomadaire($patientId, $type);
    }

    // ─────────────────────────────────────────────────────────────────────
    // CAS D'UTILISATION 5 : Gestion des seuils personnalisés
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Retourne tous les seuils d'alerte personnalisés d'un patient.
     */
    public function obtenirSeuils(string $patientId): Collection
    {
        return $this->seuilAlerteRepository->tousLesSeuils($patientId);
    }

    /**
     * Crée ou met à jour les seuils d'alerte pour un patient.
     * Seul le médecin traitant ou l'admin peut configurer les seuils.
     *
     * @param  string  $patientId  UUID du patient concerné
     * @param  Utilisateur  $configureur  Utilisateur qui configure (médecin ou admin)
     * @param  array  $donnees  Données validées (type + 4 seuils)
     */
    public function configurerSeuils(
        string $patientId,
        Utilisateur $configureur,
        array $donnees
    ): SeuilAlertePersonnalise {

        // Ajout de l'identifiant du médecin configurateur pour la traçabilité
        $donnees['patient_id'] = $patientId;
        $donnees['medecin_id'] = $configureur->id;

        return $this->seuilAlerteRepository->creerOuMettreAJour($patientId, $donnees);
    }

    /**
     * Supprime les seuils personnalisés → retour aux valeurs physiologiques par défaut.
     */
    public function reinitialiserSeuils(string $patientId, string $typeStr): bool
    {
        $type = TypeParametreVital::from($typeStr);

        return $this->seuilAlerteRepository->supprimer($patientId, $type);
    }

    // ─────────────────────────────────────────────────────────────────────
    // CAS D'UTILISATION 6 : Suppression d'une mesure
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Supprime (soft delete) une mesure.
     * Vérifie que le demandeur est bien le patient propriétaire ou un admin.
     *
     * @param  string  $mesureId  UUID de la mesure
     * @param  Utilisateur  $demandeur  Utilisateur qui demande la suppression
     *
     * @throws OperationNonAutoriseeException
     */
    public function supprimerMesure(string $mesureId, Utilisateur $demandeur): bool
    {
        $mesure = $this->parametreVitalRepository->trouverParId($mesureId);

        if (! $mesure) {
            throw new ModelNotFoundException(
                "Mesure {$mesureId} introuvable."
            );
        }

        // Vérification d'autorisation : seul le patient propriétaire ou un admin peut supprimer
        if ($mesure->patient_id !== $demandeur->id && ! $demandeur->aLaRole(RoleUtilisateur::ADMIN)) {
            throw new OperationNonAutoriseeException(
                'Vous ne pouvez supprimer que vos propres mesures.'
            );
        }

        return $this->parametreVitalRepository->supprimer($mesureId);
    }

    // ─────────────────────────────────────────────────────────────────────
    // MÉTHODES PRIVÉES
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Crée l'entité Alerte liée à une mesure hors seuils.
     * L'alerte est ensuite traitée par les Observers/Listeners
     * pour déclencher les notifications.
     *
     * @param  MesureVitale  $mesure  La mesure déclenchante
     * @param  NiveauAlerte  $niveau  Le niveau calculé
     * @param  TypeParametreVital  $type  Le type de paramètre
     * @param  array  $donnees  Données originales
     */
    private function creerAlerte(
        MesureVitale $mesure,
        NiveauAlerte $niveau,
        TypeParametreVital $type,
        array $donnees
    ): Alerte {

        $message = $this->moteurAlerte->genererMessage(
            $type,
            $niveau,
            (float) $donnees['valeur_primaire'],
            isset($donnees['valeur_secondaire']) ? (float) $donnees['valeur_secondaire'] : null
        );

        return Alerte::create([
            'patient_id' => $mesure->patient_id,
            'parametre_vital_id' => $mesure->id,
            'niveau' => $niveau->value,
            'message' => $message,
            'statut' => 'generee',
        ]);
    }
}
