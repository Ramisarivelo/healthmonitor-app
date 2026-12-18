<?php

namespace App\Repositories\Interfaces;

use App\Models\Allergie;
use App\Models\MaladieChronique;
use App\Models\Medicament;
use App\Models\ProfilMedical;
use Illuminate\Database\Eloquent\Collection;

/**
 * Interface IProfilMedicalRepository
 *
 * Principe SOLID — D (Dependency Inversion) :
 * Le service ProfilMedicalService dépend de cette abstraction,
 * jamais de l'implémentation Eloquent concrète.
 *
 * Regroupe toutes les opérations de persistance liées au profil médical :
 * - CRUD du profil principal
 * - CRUD des maladies chroniques
 * - CRUD des médicaments
 * - CRUD des allergies
 */
interface IProfilMedicalRepository
{
    // =========================================================================
    // PROFIL MÉDICAL PRINCIPAL
    // =========================================================================

    /**
     * Crée un nouveau profil médical pour un utilisateur.
     *
     * @param  string  $utilisateurId  UUID de l'utilisateur
     * @param  array  $donnees  Données du profil
     */
    public function creerProfil(string $utilisateurId, array $donnees): ProfilMedical;

    /**
     * Trouve le profil médical d'un utilisateur (avec toutes ses relations).
     */
    public function trouverParUtilisateur(string $utilisateurId): ?ProfilMedical;

    /**
     * Trouve un profil médical par son propre UUID.
     */
    public function trouverParId(string $profilId): ?ProfilMedical;

    /**
     * Met à jour les données de base du profil médical.
     *
     * @param  string  $profilId  UUID du profil
     * @param  array  $donnees  Champs à mettre à jour
     * @return ProfilMedical Profil mis à jour
     */
    public function mettreAJourProfil(string $profilId, array $donnees): ProfilMedical;

    /**
     * Supprime (soft delete) le profil médical.
     */
    public function supprimerProfil(string $profilId): bool;

    /**
     * Vérifie si un profil médical existe pour cet utilisateur.
     */
    public function profilExiste(string $utilisateurId): bool;

    // =========================================================================
    // MALADIES CHRONIQUES
    // =========================================================================

    /**
     * Ajoute une maladie chronique au profil.
     *
     * @param  string  $profilId  UUID du profil médical
     * @param  array  $donnees  Données de la maladie
     */
    public function ajouterMaladie(string $profilId, array $donnees): MaladieChronique;

    /**
     * Met à jour une maladie chronique existante.
     *
     * @param  string  $maladieId  UUID de la maladie
     */
    public function mettreAJourMaladie(string $maladieId, array $donnees): MaladieChronique;

    /**
     * Supprime (soft delete) une maladie chronique.
     */
    public function supprimerMaladie(string $maladieId): bool;

    /**
     * Retourne toutes les maladies chroniques d'un profil.
     *
     * @param  bool  $actifSeulement  Filtrer sur les maladies actives uniquement
     */
    public function listerMaladies(string $profilId, bool $actifSeulement = false): Collection;

    /**
     * Trouve une maladie chronique par son UUID.
     */
    public function trouverMaladie(string $maladieId): ?MaladieChronique;

    // =========================================================================
    // MÉDICAMENTS
    // =========================================================================

    /**
     * Ajoute un médicament au profil.
     */
    public function ajouterMedicament(string $profilId, array $donnees): Medicament;

    /**
     * Met à jour un médicament existant.
     */
    public function mettreAJourMedicament(string $medicamentId, array $donnees): Medicament;

    /**
     * Supprime (soft delete) un médicament.
     */
    public function supprimerMedicament(string $medicamentId): bool;

    /**
     * Retourne tous les médicaments d'un profil.
     *
     * @param  bool  $actifSeulement  Filtrer sur les traitements actifs uniquement
     */
    public function listerMedicaments(string $profilId, bool $actifSeulement = false): Collection;

    /**
     * Trouve un médicament par son UUID.
     */
    public function trouverMedicament(string $medicamentId): ?Medicament;

    /**
     * Retourne les médicaments arrivant à expiration prochainement.
     *
     * @param  int  $joursAvance  Nombre de jours à l'avance
     */
    public function medicamentsExpirantBientot(string $profilId, int $joursAvance = 7): Collection;

    // =========================================================================
    // ALLERGIES
    // =========================================================================

    /**
     * Ajoute une allergie au profil.
     */
    public function ajouterAllergie(string $profilId, array $donnees): Allergie;

    /**
     * Met à jour une allergie existante.
     */
    public function mettreAJourAllergie(string $allergieId, array $donnees): Allergie;

    /**
     * Supprime (soft delete) une allergie.
     */
    public function supprimerAllergie(string $allergieId): bool;

    /**
     * Retourne toutes les allergies d'un profil.
     */
    public function listerAllergies(string $profilId): Collection;

    /**
     * Trouve une allergie par son UUID.
     */
    public function trouverAllergie(string $allergieId): ?Allergie;

    /**
     * Retourne uniquement les allergies sévères (pour alertes d'urgence).
     */
    public function allergiesSeveres(string $profilId): Collection;
}
