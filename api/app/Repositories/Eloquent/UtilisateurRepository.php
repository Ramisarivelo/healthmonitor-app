<?php

namespace App\Repositories\Eloquent;

use App\Enums\RoleUtilisateur;
use App\Enums\StatutCompte;
use App\Models\Utilisateur;
use App\Repositories\Interfaces\IUtilisateurRepository;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Collection;

/**
 * UtilisateurRepository — Implémentation Eloquent de IUtilisateurRepository
 *
 * Principe SOLID — O (Open/Closed) :
 * Implémentation concrète du contrat défini par l'interface.
 * Toutes les requêtes SQL/Eloquent sont centralisées ici.
 */
class UtilisateurRepository implements IUtilisateurRepository
{
    public function __construct(
        private readonly Utilisateur $modele
    ) {}

    public function creer(array $donnees): Utilisateur
    {
        return $this->modele->create($donnees);
    }

    public function trouverParId(string $id): ?Utilisateur
    {
        return $this->modele
            ->with(['profilMedical', 'medecins', 'patients', 'famille'])
            ->find($id);
    }

    public function trouverParEmail(string $email): ?Utilisateur
    {
        return $this->modele
            ->where('email', $email)
            ->first();
    }

    public function mettreAJour(string $id, array $donnees): Utilisateur
    {
        $utilisateur = $this->modele->findOrFail($id);
        $utilisateur->update($donnees);

        return $utilisateur->refresh();
    }

    public function supprimer(string $id): bool
    {
        $utilisateur = $this->modele->findOrFail($id);

        return (bool) $utilisateur->delete();
    }

    /**
     * Supporte les filtres : role, statut, recherche (nom, prénom, email).
     *
     * CORRECTIF : ILIKE est spécifique à PostgreSQL. Si on veut supporter
     * MySQL aussi, remplacer par LIKE + strtolower(). Pour ce projet
     * (Supabase/PostgreSQL), ILIKE est correct.
     */
    public function listerTous(int $parPage = 15, array $filtres = []): LengthAwarePaginator
    {
        $requete = $this->modele->with(['profilMedical']);

        if (! empty($filtres['role'])) {
            $requete->where('role', $filtres['role']);
        }

        if (! empty($filtres['statut'])) {
            $requete->where('statut', $filtres['statut']);
        }

        if (! empty($filtres['recherche'])) {
            $terme = '%'.$filtres['recherche'].'%';
            $requete->where(function ($q) use ($terme) {
                $q->where('nom', 'ILIKE', $terme)
                    ->orWhere('prenom', 'ILIKE', $terme)
                    ->orWhere('email', 'ILIKE', $terme);
            });
        }

        return $requete->orderBy('nom')->paginate($parPage);
    }

    public function listerParRole(RoleUtilisateur $role): Collection
    {
        return $this->modele
            ->where('role', $role->value)
            ->where('statut', StatutCompte::ACTIF->value)
            ->orderBy('nom')
            ->get();
    }

    public function changerStatutActivation(string $id, bool $activer): Utilisateur
    {
        $utilisateur = $this->modele->findOrFail($id);

        $nouveauStatut = $activer
            ? StatutCompte::ACTIF->value
            : StatutCompte::SUSPENDU->value;

        $utilisateur->update(['statut' => $nouveauStatut]);

        return $utilisateur->refresh();
    }

    public function affecterPatientMedecin(string $patientId, string $medecinId): void
    {
        $patient = $this->modele->findOrFail($patientId);
        $patient->medecins()->syncWithoutDetaching([
            $medecinId => [
                'actif' => true,
                'date_affectation' => now(),
            ],
        ]);
    }

    public function retirerAffectationMedecin(string $patientId, string $medecinId): void
    {
        $patient = $this->modele->findOrFail($patientId);
        $patient->medecins()->detach($medecinId);
    }

    public function affecterPatientFamille(string $patientId, string $familleId, string $lienParente): void
    {
        $patient = $this->modele->findOrFail($patientId);
        $patient->famille()->syncWithoutDetaching([
            $familleId => [
                'actif' => false,
                'lien_parente' => $lienParente,
            ],
        ]);
    }

    public function confirmerAffectationFamille(string $patientId, string $familleId): void
    {
        $patient = $this->modele->findOrFail($patientId);
        $patient->famille()->updateExistingPivot($familleId, [
            'actif' => true,
        ]);
    }

    public function retirerAffectationFamille(string $patientId, string $familleId): void
    {
        $patient = $this->modele->findOrFail($patientId);
        $patient->famille()->detach($familleId);
    }

    public function emailExiste(string $email, ?string $exclureId = null): bool
    {
        $requete = $this->modele->where('email', $email);

        if ($exclureId) {
            $requete->where('id', '!=', $exclureId);
        }

        return $requete->exists();
    }
}
