<?php

namespace App\Repositories\Eloquent;

use App\Models\Recommandation;
use App\Repositories\Interfaces\IRecommandationRepository;
use Carbon\Carbon;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Collection;

class RecommandationRepository implements IRecommandationRepository
{
    public function __construct(
        private readonly Recommandation $modele
    ) {}

    public function creer(array $donnees): Recommandation
    {
        return $this->modele->create($donnees);
    }

    public function trouverParId(string $id): ?Recommandation
    {
        return $this->modele
            ->with(['patient:id,nom,prenom,email', 'medecin:id,nom,prenom,email'])
            ->find($id);
    }

    public function mettreAJour(string $id, array $donnees): Recommandation
    {
        $reco = $this->modele->findOrFail($id);
        $reco->update($donnees);

        return $reco->refresh();
    }

    public function supprimer(string $id): bool
    {
        $reco = $this->modele->findOrFail($id);

        return (bool) $reco->delete();
    }

    public function listerPourPatient(
        string $patientId,
        array $filtres = [],
        int $parPage = 15
    ): LengthAwarePaginator {
        $query = $this->modele
            ->pourPatient($patientId)
            ->with(['medecin:id,nom,prenom,email'])
            ->parPriorite()
            ->orderBy('created_at', 'desc');

        return $this->appliquerFiltres($query, $filtres)->paginate($parPage);
    }

    public function listerPourMedecin(
        string $medecinId,
        array $filtres = [],
        int $parPage = 15
    ): LengthAwarePaginator {
        $query = $this->modele
            ->pourMedecin($medecinId)
            ->with(['patient:id,nom,prenom,email'])
            ->parPriorite()
            ->orderBy('created_at', 'desc');

        return $this->appliquerFiltres($query, $filtres)->paginate($parPage);
    }

    private function appliquerFiltres($query, array $filtres)
    {
        if (! empty($filtres['statut'])) {
            $query->where('statut', $filtres['statut']);
        }
        if (! empty($filtres['type'])) {
            $query->where('type', $filtres['type']);
        }
        if (! empty($filtres['priorite'])) {
            $query->where('priorite', $filtres['priorite']);
        }
        if (! empty($filtres['actives_seulement'])) {
            $query->actives();
        }
        if (! empty($filtres['date_debut'])) {
            $query->where('created_at', '>=', Carbon::parse($filtres['date_debut'])->startOfDay());
        }
        if (! empty($filtres['date_fin'])) {
            $query->where('created_at', '<=', Carbon::parse($filtres['date_fin'])->endOfDay());
        }

        return $query;
    }

    public function compterActives(string $patientId): int
    {
        return $this->modele
            ->pourPatient($patientId)
            ->actives()
            ->count();
    }

    public function urgentesNonVues(string $patientId): Collection
    {
        return $this->modele
            ->pourPatient($patientId)
            ->urgentes()
            ->where('statut', Recommandation::STATUT_ENVOYEE)
            ->with(['medecin:id,nom,prenom'])
            ->orderBy('created_at', 'desc')
            ->get();
    }

    public function marquerVue(string $id): Recommandation
    {
        $reco = $this->modele->findOrFail($id);
        $reco->update([
            'statut' => Recommandation::STATUT_VUE,
            'vue_a' => now(),
        ]);

        return $reco->refresh();
    }

    public function marquerAcceptee(string $id, ?string $notes = null): Recommandation
    {
        $reco = $this->modele->findOrFail($id);
        $reco->update([
            'statut' => Recommandation::STATUT_ACCEPTEE,
            'acceptee_a' => now(),
            'notes' => $notes ?? $reco->notes,
        ]);

        return $reco->refresh();
    }

    public function marquerRefusee(string $id, string $motif): Recommandation
    {
        $reco = $this->modele->findOrFail($id);
        $reco->update([
            'statut' => Recommandation::STATUT_REFUSEE,
            'refusee_a' => now(),
            'motif_refus' => $motif,
        ]);

        return $reco->refresh();
    }

    public function marquerRealisee(string $id): Recommandation
    {
        $reco = $this->modele->findOrFail($id);
        $reco->update([
            'statut' => Recommandation::STATUT_REALISEE,
            'realisee_a' => now(),
        ]);

        return $reco->refresh();
    }

    public function expirerAutomatique(): int
    {
        $expirees = $this->modele
            ->whereIn('statut', [
                Recommandation::STATUT_ENVOYEE,
                Recommandation::STATUT_VUE,
                Recommandation::STATUT_ACCEPTEE,
            ])
            ->whereDate('date_echeance', '<', now()->toDateString())
            ->get();

        $count = 0;
        foreach ($expirees as $reco) {
            $reco->update(['statut' => Recommandation::STATUT_EXPIREE]);
            $count++;
        }

        return $count;
    }
}
