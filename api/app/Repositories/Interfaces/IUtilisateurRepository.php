<?php

namespace App\Repositories\Interfaces;

use App\Enums\RoleUtilisateur;
use App\Models\Utilisateur;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Collection;

/**
 * Interface IUtilisateurRepository
 *
 * Principe SOLID — D (Dependency Inversion) :
 * Les couches métier (Services) dépendent de cette abstraction,
 * jamais de l'implémentation concrète (Eloquent).
 */
interface IUtilisateurRepository
{
    public function creer(array $donnees): Utilisateur;

    public function trouverParId(string $id): ?Utilisateur;

    public function trouverParEmail(string $email): ?Utilisateur;

    public function mettreAJour(string $id, array $donnees): Utilisateur;

    public function supprimer(string $id): bool;

    public function listerTous(int $parPage = 15, array $filtres = []): LengthAwarePaginator;

    public function listerParRole(RoleUtilisateur $role): Collection;

    public function changerStatutActivation(string $id, bool $activer): Utilisateur;

    public function affecterPatientMedecin(string $patientId, string $medecinId): void;

    public function retirerAffectationMedecin(string $patientId, string $medecinId): void;

    public function affecterPatientFamille(string $patientId, string $familleId, string $lienParente): void;

    public function confirmerAffectationFamille(string $patientId, string $familleId): void;

    public function retirerAffectationFamille(string $patientId, string $familleId): void;

    public function emailExiste(string $email, ?string $exclureId = null): bool;
}
