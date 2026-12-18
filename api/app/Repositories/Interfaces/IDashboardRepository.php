<?php

namespace App\Repositories\Interfaces;

use App\Enums\TypeParametreVital;
use App\Models\Alerte;
use App\Models\MesureVitale;
use App\Models\ParametreVital;
use App\Models\SeuilAlertePersonnalise;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Collection;

/**
 * ============================================================
 * Interface IDashboardRepository
 * ============================================================
 *
 * Contrat de persistance pour le module Dashboard Patient.
 * Principe SOLID — D (Dependency Inversion) :
 * DashboardService dépend de cette abstraction, jamais d'Eloquent.
 *
 * Adaptée aux tables réelles :
 *   - parametres_vitaux (au lieu de mesures_vitales)
 *   - alertes (au lieu de alertes_vitales)
 *   - seuils_alerte_personnalises (au lieu de alertes_personnalisees)
 *
 * Couvre 4 domaines :
 *  A. Mesures vitales (CRUD + requêtes analytiques)
 *  B. Alertes vitales (cycle de vie)
 *  C. Seuils personnalisés (définis par le médecin)
 *  D. Agrégations statistiques (dashboard, graphiques)
 */
interface IDashboardRepository
{
    // =========================================================================
    // A. MESURES VITALES
    // =========================================================================

    /**
     * Enregistre une nouvelle mesure vitale.
     *
     * @param  array  $donnees  Données validées de la mesure
     * @return ParametreVital
     */
    public function enregistrerMesure(array $donnees): MesureVitale;

    /**
     * Trouve une mesure par son UUID.
     */
    public function trouverMesure(string $mesureId): ?MesureVitale;

    /**
     * Retourne la dernière mesure de chaque type de paramètre pour un patient.
     * Utilisé pour la section "État actuel" du dashboard.
     *
     * @return Collection<TypeParametreVital, MesureVitale>
     */
    public function dernieresMesuresParType(string $patientId): Collection;

    /**
     * Retourne la dernière mesure d'un type spécifique.
     */
    public function derniereMesureDeType(string $patientId, TypeParametreVital $type): ?MesureVitale;

    /**
     * Retourne l'historique paginé des mesures d'un patient.
     *
     * @param  array  $filtres  ['type', 'date_debut', 'date_fin', 'niveau_alerte']
     */
    public function historiquesMesures(
        string $patientId,
        int $parPage = 20,
        array $filtres = []
    ): LengthAwarePaginator;

    /**
     * Retourne les mesures d'un patient pour les N derniers jours.
     * Utilisé pour les graphiques d'évolution.
     */
    public function mesuresPourGraphique(
        string $patientId,
        TypeParametreVital $type,
        int $jours = 7
    ): Collection;

    /**
     * Invalide une mesure (ex: erreur de saisie signalée par le médecin).
     */
    public function invaliderMesure(string $mesureId, string $raisonInvalidation): MesureVitale;

    // =========================================================================
    // B. ALERTES
    // =========================================================================

    /**
     * Crée une alerte vitale liée à une mesure.
     */
    public function creerAlerte(array $donnees): Alerte;

    /**
     * Retourne les alertes actives non résolues d'un patient.
     *
     * @return Collection<Alerte>
     */
    public function alertesActives(string $patientId): Collection;

    /**
     * Retourne les alertes non lues d'un patient (badge de notification).
     *
     * @return int Nombre d'alertes non lues
     */
    public function compterAlertesNonLues(string $patientId): int;

    /**
     * Retourne l'historique paginé des alertes d'un patient.
     *
     * @param  array  $filtres  ['niveau', 'statut', 'date_debut', 'date_fin']
     */
    public function historiqueAlertes(
        string $patientId,
        int $parPage = 15,
        array $filtres = []
    ): LengthAwarePaginator;

    /**
     * Marque une alerte comme lue.
     */
    public function marquerAlerteVue(string $alerteId): Alerte;

    /**
     * Marque une alerte comme traitée avec notes.
     */
    public function traiterAlerte(string $alerteId, ?string $notes = null): Alerte;

    /**
     * Marque une alerte comme ignorée (faux positif).
     */
    public function ignorerAlerte(string $alerteId): Alerte;

    /**
     * Trouve une alerte par son UUID.
     */
    public function trouverAlerte(string $alerteId): ?Alerte;

    // =========================================================================
    // C. SEUILS PERSONNALISÉS
    // =========================================================================

    /**
     * Retourne les seuils personnalisés d'un patient pour un type de paramètre.
     * Retourne null si aucun seuil personnalisé (on utilisera les seuils par défaut).
     */
    public function seuilPersonnalise(string $patientId, TypeParametreVital $type): ?SeuilAlertePersonnalise;

    /**
     * Retourne tous les seuils personnalisés d'un patient (tous types).
     *
     * @return Collection<SeuilAlertePersonnalise>
     */
    public function tousSeuilsPersonnalises(string $patientId): Collection;

    /**
     * Crée ou met à jour les seuils personnalisés d'un paramètre.
     */
    public function definirSeuilsPersonnalises(
        string $patientId,
        string $medecinId,
        TypeParametreVital $type,
        array $seuils
    ): SeuilAlertePersonnalise;

    // =========================================================================
    // D. AGRÉGATIONS STATISTIQUES
    // =========================================================================

    /**
     * Calcule les statistiques sur N jours pour un type de paramètre.
     * Retourne : min, max, moyenne, médiane, écart-type, tendance.
     *
     * @return array{
     *   min: float|null,
     *   max: float|null,
     *   moyenne: float|null,
     *   mediane: float|null,
     *   ecart_type: float|null,
     *   tendance: string,
     *   delta: float,
     *   nb_mesures: int
     * }
     */
    public function statistiquesParametre(
        string $patientId,
        TypeParametreVital $type,
        int $jours = 7
    ): array;

    /**
     * Retourne le résumé des alertes sur N jours (comptage par niveau).
     *
     * @return array{
     *   normal: int,
     *   avertissement: int,
     *   urgence: int,
     *   total: int,
     *   non_traitees: int
     * }
     */
    public function resumeAlertes(string $patientId, int $jours = 7): array;

    /**
     * Retourne les données agrégées par heure pour les graphiques intraday.
     *
     * @param  string  $date  Format Y-m-d
     * @return Collection [{heure, moyenne, min, max, nb_mesures}]
     */
    public function agregationHoraire(
        string $patientId,
        TypeParametreVital $type,
        string $date
    ): Collection;

    /**
     * Retourne les données agrégées par jour pour les graphiques hebdo/mensuel.
     *
     * @return Collection [{date, moyenne, min, max, nb_mesures}]
     */
    public function agregationJournaliere(
        string $patientId,
        TypeParametreVital $type,
        int $jours = 7
    ): Collection;
}
