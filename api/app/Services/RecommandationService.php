<?php

namespace App\Services;

use App\Enums\RoleUtilisateur;
use App\Exceptions\OperationNonAutoriseeException;
use App\Models\Recommandation;
use App\Models\Utilisateur;
use App\Repositories\Interfaces\IRecommandationRepository;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Database\Eloquent\ModelNotFoundException;

class RecommandationService
{
    public function __construct(
        private readonly IRecommandationRepository $repository
    ) {}

    // ── Création ──────────────────────────────────────────────────────────────

    public function creer(Utilisateur $medecin, string $patientId, array $donnees): Recommandation
    {
        $this->verifierMedecin($medecin);
        $this->verifierAccesPatient($medecin->id, $patientId);

        $donnees['medecin_id'] = $medecin->id;
        $donnees['patient_id'] = $patientId;
        $donnees['statut'] = Recommandation::STATUT_ENVOYEE;

        return $this->repository->creer($donnees);
    }

    // ── Lecture ─────────────────────────────────────────────────────────────────

    public function listerPourPatient(Utilisateur $patient, array $filtres = [], int $parPage = 15): LengthAwarePaginator
    {
        $this->verifierPatient($patient);

        return $this->repository->listerPourPatient($patient->id, $filtres, $parPage);
    }

    public function listerPourMedecin(Utilisateur $medecin, array $filtres = [], int $parPage = 15): LengthAwarePaginator
    {
        $this->verifierMedecin($medecin);

        return $this->repository->listerPourMedecin($medecin->id, $filtres, $parPage);
    }

    public function trouverParId(Utilisateur $demandeur, string $id): Recommandation
    {
        $reco = $this->repository->trouverParId($id);
        if (! $reco) {
            throw new ModelNotFoundException('Recommandation introuvable.');
        }

        $this->verifierAccesRecommandation($demandeur, $reco);

        return $reco;
    }

    public function urgentesNonVues(Utilisateur $patient): Collection
    {
        $this->verifierPatient($patient);

        return $this->repository->urgentesNonVues($patient->id);
    }

    public function compterActives(Utilisateur $patient): int
    {
        $this->verifierPatient($patient);

        return $this->repository->compterActives($patient->id);
    }

    // ── Mise à jour du statut ──────────────────────────────────────────────────

    public function marquerVue(Utilisateur $demandeur, string $id): Recommandation
    {
        $reco = $this->trouverParId($demandeur, $id);

        return $this->repository->marquerVue($id);
    }

    public function marquerAcceptee(Utilisateur $demandeur, string $id, ?string $notes = null): Recommandation
    {
        $reco = $this->trouverParId($demandeur, $id);

        return $this->repository->marquerAcceptee($id, $notes);
    }

    public function marquerRefusee(Utilisateur $demandeur, string $id, string $motif): Recommandation
    {
        $reco = $this->trouverParId($demandeur, $id);

        return $this->repository->marquerRefusee($id, $motif);
    }

    public function marquerRealisee(Utilisateur $demandeur, string $id): Recommandation
    {
        $reco = $this->trouverParId($demandeur, $id);

        return $this->repository->marquerRealisee($id);
    }

    public function supprimer(Utilisateur $demandeur, string $id): bool
    {
        $reco = $this->trouverParId($demandeur, $id);

        return $this->repository->supprimer($id);
    }

    // ── Contrôle d'accès ──────────────────────────────────────────────────────

    private function verifierMedecin(Utilisateur $utilisateur): void
    {
        if (! $utilisateur->aLaRole(RoleUtilisateur::MEDECIN) &&
            ! $utilisateur->aLaRole(RoleUtilisateur::ADMIN)) {
            throw new OperationNonAutoriseeException(
                'Seuls les médecins et administrateurs peuvent effectuer cette action.'
            );
        }
    }

    private function verifierPatient(Utilisateur $utilisateur): void
    {
        if (! $utilisateur->aLaRole(RoleUtilisateur::PATIENT) &&
            ! $utilisateur->aLaRole(RoleUtilisateur::ADMIN)) {
            throw new OperationNonAutoriseeException(
                'Seuls les patients et administrateurs peuvent consulter leurs recommandations.'
            );
        }
    }

    private function verifierAccesPatient(string $medecinId, string $patientId): void
    {
        // Vérifier que le patient est bien affecté à ce médecin
        $patient = Utilisateur::find($patientId);
        if (! $patient) {
            throw new ModelNotFoundException('Patient introuvable.');
        }

        $estAffecte = $patient->medecins()
            ->where('medecin_id', $medecinId)
            ->where('actif', true)
            ->exists();

        if (! $estAffecte) {
            throw new OperationNonAutoriseeException(
                'Ce patient ne fait pas partie de votre patientèle.'
            );
        }
    }

    private function verifierAccesRecommandation(Utilisateur $demandeur, Recommandation $reco): void
    {
        if ($demandeur->aLaRole(RoleUtilisateur::ADMIN)) {
            return;
        }

        if ($demandeur->id === $reco->patient_id || $demandeur->id === $reco->medecin_id) {
            return;
        }

        throw new OperationNonAutoriseeException(
            'Vous n\'avez pas accès à cette recommandation.'
        );
    }
}
