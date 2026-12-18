<?php

namespace App\Repositories\Eloquent;

use App\Enums\StatutAlerte;
use App\Enums\TypeParametreVital;
use App\Models\Alerte;
use App\Models\MesureVitale; // ✅ Utiliser MesureVitale
use App\Models\SeuilAlertePersonnalise;
use App\Repositories\Interfaces\IDashboardRepository;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Support\Facades\DB;

/**
 * ============================================================
 * DashboardRepository — Implémentation Eloquent
 * ============================================================
 *
 * Toutes les requêtes SQL/Eloquent du module Dashboard.
 * Les Services ne savent pas COMMENT les données sont récupérées.
 *
 * ✅ CORRECTION BUG-BE-04 : Utilisation de MesureVitale
 * au lieu de ParametreVital.
 * ============================================================
 */
class DashboardRepository implements IDashboardRepository
{
    // =========================================================================
    // A. MESURES VITALES (MesureVitale)
    // =========================================================================

    public function enregistrerMesure(array $donnees): MesureVitale
    {
        return MesureVitale::create($donnees);
    }

    public function trouverMesure(string $mesureId): ?MesureVitale
    {
        return MesureVitale::with(['patient:id,nom,prenom', 'alerte'])
            ->find($mesureId);
    }

    public function dernieresMesuresParType(string $patientId): Collection
    {
        return MesureVitale::where('patient_id', $patientId)
            ->where('mesure_a', function ($sub) use ($patientId) {
                $sub->selectRaw('MAX(m2.mesure_a)')
                    ->from('mesures_vitales AS m2')
                    ->whereColumn('m2.type_parametre', 'mesures_vitales.type_parametre')
                    ->where('m2.patient_id', $patientId)
                    ->whereNull('m2.deleted_at');
            })
            ->get()
            ->keyBy(fn (MesureVitale $m) => $m->type_parametre->value);
    }

    public function derniereMesureDeType(string $patientId, TypeParametreVital $type): ?MesureVitale
    {
        return MesureVitale::where('patient_id', $patientId)
            ->where('type_parametre', $type->value)
            ->orderBy('mesure_a', 'desc')
            ->first();
    }

    public function historiquesMesures(
        string $patientId,
        int $parPage = 20,
        array $filtres = []
    ): LengthAwarePaginator {
        $query = MesureVitale::where('patient_id', $patientId)
            ->orderBy('mesure_a', 'desc');

        if (! empty($filtres['type'])) {
            $query->where('type_parametre', $filtres['type']);
        }
        if (! empty($filtres['date_debut'])) {
            $query->where('mesure_a', '>=', $filtres['date_debut']);
        }
        if (! empty($filtres['date_fin'])) {
            $query->where('mesure_a', '<=', $filtres['date_fin'].' 23:59:59');
        }
        if (! empty($filtres['niveau_alerte'])) {
            $query->where('niveau_alerte', $filtres['niveau_alerte']);
        }

        return $query->paginate($parPage);
    }

    public function mesuresPourGraphique(
        string $patientId,
        TypeParametreVital $type,
        int $jours = 7
    ): Collection {
        return MesureVitale::where('patient_id', $patientId)
            ->where('type_parametre', $type->value)
            ->where('mesure_a', '>=', now()->subDays($jours))
            ->orderBy('mesure_a', 'asc')
            ->get(['id', 'valeur', 'unite', 'niveau_alerte', 'mesure_a', 'source']);
    }

    public function invaliderMesure(string $mesureId, string $raisonInvalidation): MesureVitale
    {
        $mesure = MesureVitale::findOrFail($mesureId);
        $notesActuelles = $mesure->notes ?? '';
        $mesure->update([
            'notes' => trim($notesActuelles."\n[INVALIDATION] ".$raisonInvalidation.' (le '.now()->toDateTimeString().')'),
        ]);

        return $mesure->refresh();
    }

    // =========================================================================
    // B. ALERTES (Alerte)
    // =========================================================================

    public function creerAlerte(array $donnees): Alerte
    {
        return Alerte::create($donnees);
    }

    public function alertesActives(string $patientId): Collection
    {
        return Alerte::where('patient_id', $patientId)
            ->whereIn('statut', StatutAlerte::valeursActives())
            ->with('parametreVital')
            ->orderByRaw("
                CASE niveau
                    WHEN 'urgence'       THEN 1
                    WHEN 'avertissement' THEN 2
                    ELSE 3
                END
            ")
            ->orderBy('created_at', 'desc')
            ->get();
    }

    public function compterAlertesNonLues(string $patientId): int
    {
        return Alerte::where('patient_id', $patientId)
            ->whereIn('statut', [StatutAlerte::GENEREE->value, StatutAlerte::ENVOYEE->value])
            ->count();
    }

    public function historiqueAlertes(
        string $patientId,
        int $parPage = 15,
        array $filtres = []
    ): LengthAwarePaginator {
        $query = Alerte::where('patient_id', $patientId)
            ->with('parametreVital')
            ->orderBy('created_at', 'desc');

        if (! empty($filtres['niveau'])) {
            $query->where('niveau', $filtres['niveau']);
        }
        if (! empty($filtres['statut'])) {
            $query->where('statut', $filtres['statut']);
        }
        if (! empty($filtres['date_debut'])) {
            $query->where('created_at', '>=', $filtres['date_debut']);
        }
        if (! empty($filtres['date_fin'])) {
            $query->where('created_at', '<=', $filtres['date_fin'].' 23:59:59');
        }

        return $query->paginate($parPage);
    }

    public function marquerAlerteVue(string $alerteId): Alerte
    {
        $alerte = Alerte::findOrFail($alerteId);
        if (in_array($alerte->statut->value, [StatutAlerte::GENEREE->value, StatutAlerte::ENVOYEE->value])) {
            $alerte->transitionnerVers(StatutAlerte::ACQUITTEE);
        }

        return $alerte->refresh();
    }

    public function traiterAlerte(string $alerteId, ?string $notes = null): Alerte
    {
        $alerte = Alerte::findOrFail($alerteId);
        $alerte->transitionnerVers(StatutAlerte::RESOLUE, [
            'note_resolution' => $notes,
            'resolue_a' => now(),
        ]);

        return $alerte->refresh();
    }

    public function ignorerAlerte(string $alerteId): Alerte
    {
        $alerte = Alerte::findOrFail($alerteId);
        $alerte->transitionnerVers(StatutAlerte::FAUX_POSITIF);

        return $alerte->refresh();
    }

    public function trouverAlerte(string $alerteId): ?Alerte
    {
        return Alerte::with('parametreVital')->find($alerteId);
    }

    // =========================================================================
    // C. SEUILS PERSONNALISÉS (SeuilAlertePersonnalise)
    // =========================================================================

    public function seuilPersonnalise(string $patientId, TypeParametreVital $type): ?SeuilAlertePersonnalise
    {
        return SeuilAlertePersonnalise::where('patient_id', $patientId)
            ->where('type', $type->value)
            ->where('actif', true)
            ->first();
    }

    public function tousSeuilsPersonnalises(string $patientId): Collection
    {
        return SeuilAlertePersonnalise::where('patient_id', $patientId)
            ->where('actif', true)
            ->with('medecin:id,nom,prenom')
            ->get();
    }

    public function definirSeuilsPersonnalises(
        string $patientId,
        string $medecinId,
        TypeParametreVital $type,
        array $seuils
    ): SeuilAlertePersonnalise {
        return SeuilAlertePersonnalise::updateOrCreate(
            [
                'patient_id' => $patientId,
                'type' => $type->value,
            ],
            array_merge($seuils, [
                'medecin_id' => $medecinId,
                'actif' => true,
            ])
        );
    }

    // =========================================================================
    // D. AGRÉGATIONS STATISTIQUES
    // =========================================================================

    public function statistiquesParametre(
        string $patientId,
        TypeParametreVital $type,
        int $jours = 7
    ): array {
        $row = MesureVitale::where('patient_id', $patientId)
            ->where('type_parametre', $type->value)
            ->where('mesure_a', '>=', now()->subDays($jours))
            ->selectRaw('
                MIN(valeur)                              AS val_min,
                MAX(valeur)                              AS val_max,
                AVG(valeur)                              AS val_moyenne,
                STDDEV(valeur)                           AS val_ecart_type,
                PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY valeur) AS val_mediane,
                COUNT(*)                                 AS nb_mesures,
                AVG(CASE WHEN mesure_a >= NOW() - INTERVAL \'3.5 days\'
                         THEN valeur END)
                - AVG(CASE WHEN mesure_a <  NOW() - INTERVAL \'3.5 days\'
                           THEN valeur END)              AS delta_tendance
            ')
            ->first();

        if (! $row || $row->nb_mesures == 0) {
            return [
                'min' => null,
                'max' => null,
                'moyenne' => null,
                'mediane' => null,
                'ecart_type' => null,
                'tendance' => 'insuffisant',
                'nb_mesures' => 0,
            ];
        }

        $delta = (float) ($row->delta_tendance ?? 0);
        $tendance = match (true) {
            abs($delta) < 0.5 => 'stable',
            $delta > 0 => 'hausse',
            default => 'baisse',
        };

        return [
            'min' => round((float) $row->val_min, 2),
            'max' => round((float) $row->val_max, 2),
            'moyenne' => round((float) $row->val_moyenne, 2),
            'mediane' => round((float) $row->val_mediane, 2),
            'ecart_type' => round((float) $row->val_ecart_type, 2),
            'tendance' => $tendance,
            'delta' => round($delta, 2),
            'nb_mesures' => (int) $row->nb_mesures,
        ];
    }

    public function resumeAlertes(string $patientId, int $jours = 7): array
    {
        $base = Alerte::where('patient_id', $patientId)
            ->where('created_at', '>=', now()->subDays($jours));

        $counts = (clone $base)
            ->selectRaw('niveau, COUNT(*) AS nb')
            ->groupBy('niveau')
            ->pluck('nb', 'niveau')
            ->toArray();

        return [
            'normal' => (int) ($counts['normal'] ?? 0),
            'avertissement' => (int) ($counts['avertissement'] ?? 0),
            'urgence' => (int) ($counts['urgence'] ?? 0),
            'total' => array_sum($counts),
            'non_traitees' => (clone $base)->whereIn('statut', StatutAlerte::valeursActives())->count(),
        ];
    }

    public function agregationHoraire(
        string $patientId,
        TypeParametreVital $type,
        string $date
    ): Collection {
        return DB::table('mesures_vitales')
            ->where('patient_id', $patientId)
            ->where('type_parametre', $type->value)
            ->whereBetween('mesure_a', [$date.' 00:00:00', $date.' 23:59:59'])
            ->selectRaw('
                EXTRACT(HOUR FROM mesure_a)  AS heure,
                AVG(valeur)                  AS moyenne,
                MIN(valeur)                  AS min,
                MAX(valeur)                  AS max,
                COUNT(*)                     AS nb_mesures
            ')
            ->groupByRaw('EXTRACT(HOUR FROM mesure_a)')
            ->orderBy('heure')
            ->get()
            ->map(fn ($row) => [
                'heure' => (int) $row->heure,
                'moyenne' => round((float) $row->moyenne, 2),
                'min' => round((float) $row->min, 2),
                'max' => round((float) $row->max, 2),
                'nb_mesures' => (int) $row->nb_mesures,
            ]);
    }

    public function agregationJournaliere(
        string $patientId,
        TypeParametreVital $type,
        int $jours = 7
    ): Collection {
        return DB::table('mesures_vitales')
            ->where('patient_id', $patientId)
            ->where('type_parametre', $type->value)
            ->where('mesure_a', '>=', now()->subDays($jours))
            ->selectRaw('
                DATE(mesure_a)               AS date,
                AVG(valeur)                  AS moyenne,
                MIN(valeur)                  AS min,
                MAX(valeur)                  AS max,
                COUNT(*)                     AS nb_mesures
            ')
            ->groupByRaw('DATE(mesure_a)')
            ->orderBy('date', 'asc')
            ->get()
            ->map(fn ($row) => [
                'date' => $row->date,
                'moyenne' => round((float) $row->moyenne, 2),
                'min' => round((float) $row->min, 2),
                'max' => round((float) $row->max, 2),
                'nb_mesures' => (int) $row->nb_mesures,
            ]);
    }
}
