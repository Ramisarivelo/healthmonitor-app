<?php

namespace App\Repositories\Interfaces;

use App\Models\Utilisateur;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Collection;

/**
 * ============================================================
 * Interface IFamilleRepository
 * ============================================================
 *
 * Contrat de persistance pour le module Famille.
 * Aligné sur le schéma réel : table pivot `patient_famille`
 * et table `alertes` (pas d'entité LienFamille ou NotificationFamille).
 *
 * Méthodes réellement utilisées par FamilleService.
 */
interface IFamilleRepository
{
    /**
     * Récupère la liste des patients liés à un proche (via patient_famille).
     * Retourne une collection d'objets Utilisateur avec la relation pivot chargée.
     *
     * @param  string  $familleId  UUID du proche
     * @param  bool  $actifsSeulements  Filtrer sur les liens actifs (pivot.actif = true)
     * @return Collection<Utilisateur>
     */
    public function patientsDelaFamille(string $familleId, bool $actifsSeulements = true): Collection;

    /**
     * Récupère les alertes (table `alertes`) des patients liés à un proche,
     * triées par niveau décroissant (urgence en premier).
     *
     * @return Collection Collection d'Alertes
     */
    public function alertesDesPatients(string $familleId): Collection;

    /**
     * Marque une alerte comme "vue" par le proche.
     * Dans le schéma actuel, on peut :
     *   - soit ajouter une colonne `vue_par_famille` à la table `alertes`,
     *   - soit utiliser une table de liaison,
     *   - soit considérer que l'acquittement (statut 'acquittee') est réservé
     *     au patient/médecin ; pour la famille on pourrait créer une entrée
     *     dans une table d'historique des vues.
     * La méthode est définie pour répondre aux besoins du FamilleController.
     *
     * @param  string  $alerteId  UUID de l'alerte
     * @param  string  $familleId  UUID du proche
     */
    public function marquerAlerteVue(string $alerteId, string $familleId): void;

    /**
     * Récupère l'historique des notifications (table `historiques_notifications`)
     * pour un proche, avec possibilité de filtrer par patient.
     *
     * @param  array  $filtres  ['patient_id', 'type', 'date_debut', 'date_fin', ...]
     */
    public function historiqueNotifications(string $familleId, int $parPage, array $filtres = []): LengthAwarePaginator;

    /**
     * Retourne un résumé simplifié d'un patient pour la famille.
     * Contient uniquement les informations autorisées (état général,
     * dernières alertes, pas de détails médicaux complets).
     *
     * @param  string  $familleId  Pour vérifier les permissions du lien
     */
    public function resumePatientPourFamille(string $patientId, string $familleId): array;
}
