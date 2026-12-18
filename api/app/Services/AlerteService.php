<?php

namespace App\Services;

use App\Enums\NiveauAlerte;
use App\Enums\RoleUtilisateur;
use App\Enums\StatutAlerte;
use App\Enums\TypeParametreVital;
use App\Events\AlerteGeneree;
use App\Exceptions\OperationNonAutoriseeException;
use App\Exceptions\TransitionStatutInvalideException;
use App\Models\Alerte;
use App\Models\Utilisateur;
use App\Repositories\Interfaces\IAlertRepository;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Database\Eloquent\ModelNotFoundException;

/**
 * ============================================================
 * Service AlerteService — Orchestrateur du Module E
 * ============================================================
 *
 * Ce service est le cœur du module Alertes Intelligentes.
 * Il orchestre tous les cas d'utilisation liés aux alertes :
 *
 *   1. Génération automatique (appelé par ParametreVitalService)
 *   2. Accusé de réception (acquitter)
 *   3. Clôture d'alerte (resoudre)
 *   4. Signalement de faux positif
 *   5. Résolution automatique (nouvelle mesure normale)
 *   6. Consultation (liste, détail, dashboard)
 *   7. Ré-escalade (alertes urgence ignorées)
 *
 * Principes Clean Architecture appliqués :
 *   - Dépend uniquement de l'interface IAlertRepository
 *   - Déclenche les événements (AlerteGeneree) pour découpler
 *     la génération de l'envoi des notifications
 *   - Les contrôleurs sont thin (délèguent tout ici)
 *
 * Principe SOLID — SRP :
 *   Ce service ne sait PAS envoyer des notifications (→ Listener)
 *   Il ne sait PAS évaluer les seuils (→ MoteurAlerteService)
 *   Il ne sait PAS accéder à la base (→ Repository)
 * ============================================================
 */
class AlerteService
{
    public function __construct(
        private readonly IAlertRepository $alertRepository,
        private readonly MoteurAlerteService $moteurAlerte,
    ) {}

    // ─────────────────────────────────────────────────────────────────────
    // CAS D'UTILISATION 1 : Génération automatique d'une alerte
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Génère une alerte médicale après détection d'un paramètre hors seuils.
     *
     * Pipeline :
     *   1. Persistance de l'alerte en statut GENEREE
     *   2. Dispatch de l'événement AlerteGeneree
     *      → EnvoyerNotificationsAlerteListener (asynchrone)
     *      → Marque l'alerte ENVOYEE après envoi
     *
     * Appelé par ParametreVitalService.enregistrerMesure()
     * quand le MoteurAlerteService retourne AVERTISSEMENT ou URGENCE.
     *
     * @param  string  $patientId  UUID du patient
     * @param  string  $parametreVitalId  UUID de la mesure déclenchante
     * @param  NiveauAlerte  $niveau  Niveau calculé par le moteur
     * @param  TypeParametreVital  $type  Type de paramètre
     * @param  float  $valeurPrimaire  Valeur mesurée
     * @param  float|null  $valeurSecondaire  Valeur secondaire (tension)
     * @return Alerte L'alerte générée
     */
    public function genererAlerte(
        string $patientId,
        string $parametreVitalId,
        NiveauAlerte $niveau,
        TypeParametreVital $type,
        float $valeurPrimaire,
        ?float $valeurSecondaire = null
    ): Alerte {

        // Génération du message lisible par le moteur d'alertes
        $message = $this->moteurAlerte->genererMessage(
            $type,
            $niveau,
            $valeurPrimaire,
            $valeurSecondaire
        );

        // Persistance de l'alerte avec le statut initial GENEREE
        $alerte = $this->alertRepository->creer([
            'patient_id' => $patientId,
            'parametre_vital_id' => $parametreVitalId,
            'niveau' => $niveau->value,
            'statut' => StatutAlerte::GENEREE->value,
            'message' => $message,
            'notifications_envoyees' => false,
        ]);

        // Dispatch de l'événement → traitement asynchrone des notifications
        // Le Listener s'occupe d'envoyer et de marquer l'alerte ENVOYEE
        AlerteGeneree::dispatch($alerte);

        return $alerte;
    }

    // ─────────────────────────────────────────────────────────────────────
    // CAS D'UTILISATION 2 : Accusé de réception
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Accuse réception d'une alerte.
     * L'utilisateur confirme qu'il est informé et prend la situation en charge.
     *
     * Transitions autorisées :
     *   ENVOYEE → ACQUITTEE
     *
     * Accesseurs autorisés :
     *   - Le patient concerné
     *   - Un médecin traitant du patient
     *   - Un administrateur
     *
     * @param  string  $alerteId  UUID de l'alerte
     * @param  Utilisateur  $demandeur  Utilisateur qui acquitte
     *
     * @throws OperationNonAutoriseeException Si accès non autorisé
     * @throws TransitionStatutInvalideException Si statut incompatible
     */
    public function acquitter(string $alerteId, Utilisateur $demandeur): Alerte
    {
        $alerte = $this->chargerEtVerifierAcces($alerteId, $demandeur);

        // Délégation à la méthode métier du modèle (machine à états)
        $alerte->acquitter($demandeur->id);

        return $alerte->refresh();
    }

    // ─────────────────────────────────────────────────────────────────────
    // CAS D'UTILISATION 3 : Clôture d'une alerte
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Clôture une alerte (situation revenue à la normale).
     * L'alerte passe au statut RESOLUE.
     *
     * Transitions autorisées :
     *   ENVOYEE | ACQUITTEE → RESOLUE
     *
     * @param  string  $alerteId  UUID de l'alerte
     * @param  Utilisateur  $demandeur  Utilisateur qui clôture
     * @param  string|null  $note  Note de clôture optionnelle
     *
     * @throws OperationNonAutoriseeException
     * @throws TransitionStatutInvalideException
     */
    public function resoudre(string $alerteId, Utilisateur $demandeur, ?string $note = null): Alerte
    {
        $alerte = $this->chargerEtVerifierAcces($alerteId, $demandeur);

        $alerte->resoudre($demandeur->id, $note);

        return $alerte->refresh();
    }

    // ─────────────────────────────────────────────────────────────────────
    // CAS D'UTILISATION 4 : Signalement de faux positif
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Signale l'alerte comme faux positif.
     * Le patient indique que la mesure était erronée (mauvaise saisie,
     * capteur défaillant, mesure prise en mauvaises conditions…).
     *
     * Transitions autorisées :
     *   ENVOYEE | ACQUITTEE → FAUX_POSITIF
     *
     * @param  string  $alerteId  UUID de l'alerte
     * @param  Utilisateur  $demandeur  Utilisateur signataire
     * @param  string|null  $raison  Explication du faux positif
     *
     * @throws OperationNonAutoriseeException
     * @throws TransitionStatutInvalideException
     */
    public function signalerFauxPositif(
        string $alerteId,
        Utilisateur $demandeur,
        ?string $raison = null
    ): Alerte {

        $alerte = $this->chargerEtVerifierAcces($alerteId, $demandeur);

        $alerte->signalerFauxPositif($demandeur->id, $raison);

        return $alerte->refresh();
    }

    // ─────────────────────────────────────────────────────────────────────
    // CAS D'UTILISATION 5 : Résolution automatique
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Résout automatiquement les alertes actives d'un paramètre
     * quand une nouvelle mesure normale est enregistrée.
     *
     * Appelé par ParametreVitalService.enregistrerMesure()
     * lorsque le niveau calculé est NORMAL.
     *
     * Exemple :
     *   1. Mesure FC = 140 bpm → URGENCE créée
     *   2. Mesure FC = 75 bpm  → NORMAL → cette méthode résout l'urgence
     *
     * @param  string  $patientId  UUID du patient
     * @param  string  $typeParametre  Valeur de TypeParametreVital
     * @return int Nombre d'alertes résolues
     */
    public function resoudreAlertesAutomatiquement(string $patientId, string $typeParametre): int
    {
        return $this->alertRepository->resoudreAlertesParParametre($patientId, $typeParametre);
    }

    // ─────────────────────────────────────────────────────────────────────
    // CAS D'UTILISATION 6 : Consultation
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Retourne les alertes actives d'un patient (triées par criticité).
     */
    public function alertesActives(string $patientId): Collection
    {
        return $this->alertRepository->alertesActives($patientId);
    }

    /**
     * Retourne l'historique paginé des alertes.
     *
     * @param  array  $filtres  ['niveau', 'statut', 'date_debut', 'date_fin']
     */
    public function historique(
        string $patientId,
        array $filtres = [],
        int $parPage = 15
    ): LengthAwarePaginator {
        return $this->alertRepository->historique($patientId, $filtres, $parPage);
    }

    /**
     * Retourne le détail complet d'une alerte.
     *
     * @param  string  $alerteId  UUID de l'alerte
     * @param  Utilisateur  $demandeur  Pour vérification d'accès
     *
     * @throws OperationNonAutoriseeException
     */
    public function trouverParId(string $alerteId, Utilisateur $demandeur): Alerte
    {
        $alerte = $this->alertRepository->trouverParId($alerteId);

        if (! $alerte) {
            throw new ModelNotFoundException("Alerte {$alerteId} introuvable.");
        }

        // Vérification d'accès
        $this->verifierAcces($alerte, $demandeur);

        return $alerte;
    }

    /**
     * Retourne le comptage des alertes actives (pour les badges Flutter).
     *
     * @return array ['urgence' => int, 'avertissement' => int, 'total' => int]
     */
    public function compterAlertesActives(string $patientId): array
    {
        return $this->alertRepository->compterAlertesActives($patientId);
    }

    /**
     * Retourne les urgences actives pour le dashboard médecin.
     */
    public function urgencesPourMedecin(string $medecinId): Collection
    {
        return $this->alertRepository->urgencesActivesPourMedecin($medecinId);
    }

    /**
     * Retourne les statistiques globales (dashboard administrateur).
     */
    public function statistiquesGlobales(): array
    {
        return $this->alertRepository->statistiquesGlobales();
    }

    // ─────────────────────────────────────────────────────────────────────
    // CAS D'UTILISATION 7 : Ré-escalade automatique
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Ré-escalade les urgences non acquittées depuis trop longtemps.
     * Appelé par un job planifié (scheduler) toutes les 5 minutes.
     *
     * Politique : une URGENCE non acquittée après 15 minutes
     * déclenche une nouvelle notification aux proches et au médecin.
     *
     * @param  int  $seuilMinutes  Durée avant ré-escalade (défaut: 15 min)
     * @return int Nombre d'alertes ré-escaladées
     */
    public function reEscalerUrgencesIgnorees(int $seuilMinutes = 15): int
    {
        $alertes = $this->alertRepository->alertesNonAcquitteesDepuis($seuilMinutes);

        $compteur = 0;
        foreach ($alertes as $alerte) {
            if ($alerte->necessiteReEscalade()) {
                // Déclenche à nouveau l'événement (= renvoie les notifications)
                AlerteGeneree::dispatch($alerte);
                $compteur++;
            }
        }

        return $compteur;
    }

    // ─────────────────────────────────────────────────────────────────────
    // MÉTHODES PRIVÉES — Contrôle d'accès
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Charge une alerte et vérifie que le demandeur y a accès.
     *
     * @throws ModelNotFoundException
     * @throws OperationNonAutoriseeException
     */
    private function chargerEtVerifierAcces(string $alerteId, Utilisateur $demandeur): Alerte
    {
        $alerte = $this->alertRepository->trouverParId($alerteId);

        if (! $alerte) {
            throw new ModelNotFoundException("Alerte {$alerteId} introuvable.");
        }

        $this->verifierAcces($alerte, $demandeur);

        return $alerte;
    }

    /**
     * Vérifie que l'utilisateur a le droit d'agir sur cette alerte.
     *
     * Règles d'accès :
     *   - Le patient concerné peut agir sur ses propres alertes
     *   - Un médecin traitant du patient peut agir
     *   - Un administrateur a accès à toutes les alertes
     *
     * @throws OperationNonAutoriseeException
     */
    private function verifierAcces(Alerte $alerte, Utilisateur $demandeur): void
    {
        // Administrateur : accès total
        if ($demandeur->aLaRole(RoleUtilisateur::ADMIN)) {
            return;
        }

        // Patient propriétaire de l'alerte
        if ($alerte->patient_id === $demandeur->id) {
            return;
        }

        // Médecin traitant du patient
        if ($demandeur->aLaRole(RoleUtilisateur::MEDECIN)) {
            $estMedecinDuPatient = $alerte->patient
                ->medecins()
                ->where('medecin_id', $demandeur->id)
                ->where('actif', true)
                ->exists();

            if ($estMedecinDuPatient) {
                return;
            }
        }

        throw new OperationNonAutoriseeException(
            'Vous n\'avez pas le droit d\'accéder à cette alerte.'
        );
    }
}
