<?php

namespace App\Repositories\Interfaces;

use App\Enums\TypeParametreVital;
use App\Models\SeuilAlertePersonnalise;
use Illuminate\Database\Eloquent\Collection;

/**
 * ============================================================
 * Interface ISeuilAlerteRepository
 * ============================================================
 *
 * Contrat de persistance pour les seuils d'alerte personnalisés.
 * Utilisé par MoteurAlerteService, DashboardMedecinService, ParametreVitalService.
 *
 * Principe SOLID — D (Dependency Inversion) :
 *   Les services dépendent de cette abstraction, jamais d'Eloquent.
 * ============================================================
 */
interface ISeuilAlerteRepository
{
    /**
     * Trouve le seuil personnalisé d'un patient pour un type de paramètre.
     * Retourne null si aucun seuil personnalisé (on utilisera les défauts physiologiques).
     */
    public function trouverParPatientEtType(
        string $patientId,
        TypeParametreVital $type
    ): ?SeuilAlertePersonnalise;

    /**
     * Retourne tous les seuils actifs d'un patient (tous types confondus).
     *
     * @return Collection<SeuilAlertePersonnalise>
     */
    public function tousLesSeuils(string $patientId): Collection;

    /**
     * Crée ou met à jour les seuils pour un patient/type.
     * Garantit l'unicité de la paire (patient_id, type).
     *
     * @param  array  $donnees  [type, min_urgence_primaire, max_urgence_primaire, ...]
     */
    public function creerOuMettreAJour(string $patientId, array $donnees): SeuilAlertePersonnalise;

    /**
     * Supprime (désactive) le seuil personnalisé d'un patient pour un type.
     * Retourne true si supprimé, false si introuvable.
     */
    public function supprimer(string $patientId, TypeParametreVital $type): bool;
}
