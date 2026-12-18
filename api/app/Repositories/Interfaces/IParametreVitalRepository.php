<?php

namespace App\Repositories\Interfaces;

use App\Enums\TypeParametreVital;
use App\Models\MesureVitale;
use Carbon\Carbon;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Collection;

/**
 * ============================================================
 * Interface IParametreVitalRepository
 * ============================================================
 *
 * Contrat définissant toutes les opérations de persistance
 * autorisées sur les paramètres vitaux.
 *
 * Principe SOLID — D (Dependency Inversion) :
 *   Les services dépendent de cette interface abstraite, pas de
 *   l'implémentation Eloquent concrète. On peut ainsi :
 *   - Remplacer Eloquent par une autre ORM sans toucher aux services
 *   - Créer un FakeRepository pour les tests unitaires
 * ============================================================
 */
interface IParametreVitalRepository
{
    /**
     * Persiste une nouvelle mesure en base.
     *
     * @param  array  $donnees  Données validées + niveau d'alerte calculé
     * @return MesureVitale La mesure créée avec son UUID
     */
    public function creer(array $donnees): MesureVitale;

    /**
     * Retourne une mesure par son UUID (avec la relation alerte chargée).
     *
     * @param  string  $id  UUID de la mesure
     */
    public function trouverParId(string $id): ?MesureVitale;

    /**
     * Retourne l'historique paginé d'un patient, optionnellement
     * filtré par type de paramètre.
     *
     * @param  string  $patientId  UUID du patient
     * @param  TypeParametreVital|null  $type  Filtre optionnel sur le type
     * @param  int  $parPage  Éléments par page
     * @param  array  $filtres  Filtres additionnels (date_debut, date_fin…)
     */
    public function historique(
        string $patientId,
        ?TypeParametreVital $type = null,
        int $parPage = 20,
        array $filtres = []
    ): LengthAwarePaginator;

    /**
     * Retourne les N dernières mesures d'un type donné pour un patient.
     * Utilisé pour le calcul de tendance (données récentes seulement).
     *
     * @param  string  $patientId  UUID du patient
     * @param  TypeParametreVital  $type  Type de paramètre
     * @param  int  $nombreMax  Nombre max de mesures à retourner
     */
    public function dernieresMesures(
        string $patientId,
        TypeParametreVital $type,
        int $nombreMax = 10
    ): Collection;

    /**
     * Retourne la dernière mesure (la plus récente) d'un type donné.
     * Utilisé pour afficher les valeurs actuelles sur le dashboard.
     */
    public function derniereMesure(string $patientId, TypeParametreVital $type): ?MesureVitale;

    /**
     * Retourne toutes les dernières mesures (une par type) pour un patient.
     * Construit le snapshot "tableau de bord" affiché à l'écran principal.
     *
     * @return Collection Collection de ParametreVital, une par type
     */
    public function dernieresMesuresParType(string $patientId): Collection;

    /**
     * Retourne les mesures d'un patient dans une fenêtre temporelle.
     * Utilisé pour les graphiques journaliers / hebdomadaires.
     */
    public function mesuresDansPeriode(
        string $patientId,
        TypeParametreVital $type,
        Carbon $debut,
        Carbon $fin
    ): Collection;

    /**
     * Retourne les mesures d'un patient pour une période donnée.
     *
     * @param  Carbon|string  $debut
     * @param  Carbon|string  $fin
     */
    public function mesuresPourPeriode(
        string $patientId,
        $debut,
        $fin,
        ?TypeParametreVital $type = null
    ): Collection;

    /**
     * Supprime (soft delete) une mesure.
     * Seul le patient propriétaire ou un admin peut supprimer.
     *
     * @param  string  $id  UUID de la mesure
     */
    public function supprimer(string $id): bool;

    /**
     * Compte le nombre de mesures d'un patient aujourd'hui.
     * Utile pour les statistiques quotidiennes.
     */
    public function compterMesuresAujourdhui(string $patientId): int;
}
