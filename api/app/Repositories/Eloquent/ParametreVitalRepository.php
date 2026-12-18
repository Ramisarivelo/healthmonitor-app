<?php

namespace App\Repositories\Eloquent;

use App\Enums\TypeParametreVital;
use App\Models\MesureVitale; // ✅ Utiliser MesureVitale au lieu de ParametreVital
use App\Repositories\Interfaces\IParametreVitalRepository;
use Carbon\Carbon;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Collection;

/**
 * ============================================================
 * ParametreVitalRepository — Implémentation Eloquent
 * ============================================================
 *
 * Contient TOUTES les requêtes SQL/Eloquent liées aux mesures.
 * Les services appellent cette classe via l'interface, jamais
 * directement (respect du DIP).
 *
 * ✅ CORRECTION BUG-BE-14 : Utilisation de MesureVitale (table mesures_vitales)
 * au lieu de ParametreVital.
 * ============================================================
 */
class ParametreVitalRepository implements IParametreVitalRepository
{
    public function __construct(
        private readonly MesureVitale $modele // ✅ Changement de modèle
    ) {}

    /**
     * {@inheritdoc}
     */
    public function creer(array $donnees): MesureVitale
    {
        return $this->modele->create($donnees);
    }

    /**
     * {@inheritdoc}
     */
    public function trouverParId(string $id): ?MesureVitale
    {
        return $this->modele
            ->with(['alerte', 'patient:id,nom,prenom'])
            ->find($id);
    }

    /**
     * {@inheritdoc}
     */
    public function historique(
        string $patientId,
        ?TypeParametreVital $type = null,
        int $parPage = 20,
        array $filtres = []
    ): LengthAwarePaginator {

        $requete = $this->modele
            ->where('patient_id', $patientId)
            ->with(['alerte']);

        if ($type !== null) {
            $requete->where('type_parametre', $type->value);
        }

        if (! empty($filtres['date_debut'])) {
            $requete->where('mesure_a', '>=', Carbon::parse($filtres['date_debut'])->startOfDay());
        }
        if (! empty($filtres['date_fin'])) {
            $requete->where('mesure_a', '<=', Carbon::parse($filtres['date_fin'])->endOfDay());
        }

        if (! empty($filtres['niveau_alerte'])) {
            $requete->where('niveau_alerte', $filtres['niveau_alerte']);
        }

        if (! empty($filtres['source'])) {
            $requete->where('source', $filtres['source']);
        }

        return $requete->orderBy('mesure_a', 'desc')->paginate($parPage);
    }

    /**
     * {@inheritdoc}
     */
    public function dernieresMesures(
        string $patientId,
        TypeParametreVital $type,
        int $nombreMax = 10
    ): Collection {

        return $this->modele
            ->where('patient_id', $patientId)
            ->where('type_parametre', $type->value)
            ->orderBy('mesure_a', 'desc')
            ->limit($nombreMax)
            ->get();
    }

    /**
     * {@inheritdoc}
     */
    public function derniereMesure(string $patientId, TypeParametreVital $type): ?MesureVitale
    {
        return $this->modele
            ->where('patient_id', $patientId)
            ->where('type_parametre', $type->value)
            ->orderBy('mesure_a', 'desc')
            ->first();
    }

    /**
     * {@inheritdoc}
     */
    public function dernieresMesuresParType(string $patientId): Collection
    {
        $dernierIds = $this->modele
            ->selectRaw('DISTINCT ON (type_parametre) id, type_parametre, mesure_a')
            ->where('patient_id', $patientId)
            ->whereNull('deleted_at')
            ->orderByRaw('type_parametre, mesure_a DESC')
            ->pluck('id');

        return $this->modele
            ->whereIn('id', $dernierIds)
            ->orderBy('type_parametre')
            ->get();
    }

    /**
     * {@inheritdoc}
     */
    public function mesuresDansPeriode(
        string $patientId,
        TypeParametreVital $type,
        Carbon $debut,
        Carbon $fin
    ): Collection {

        return $this->modele
            ->where('patient_id', $patientId)
            ->where('type_parametre', $type->value)
            ->whereBetween('mesure_a', [$debut, $fin])
            ->orderBy('mesure_a', 'asc')
            ->get();
    }

    /**
     * {@inheritdoc}
     */
    public function mesuresPourPeriode(
        string $patientId,
        $debut,
        $fin,
        ?TypeParametreVital $type = null
    ): Collection {
        $query = $this->modele
            ->where('patient_id', $patientId)
            ->whereBetween('mesure_a', [Carbon::parse($debut), Carbon::parse($fin)])
            ->orderBy('mesure_a', 'asc');

        if ($type !== null) {
            $query->where('type_parametre', $type->value);
        }

        return $query->get();
    }

    /**
     * {@inheritdoc}
     */
    public function supprimer(string $id): bool
    {
        $mesure = $this->modele->findOrFail($id);

        return (bool) $mesure->delete();
    }

    /**
     * {@inheritdoc}
     */
    public function compterMesuresAujourdhui(string $patientId): int
    {
        return $this->modele
            ->where('patient_id', $patientId)
            ->whereDate('mesure_a', today())
            ->count();
    }
}
