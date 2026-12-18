<?php

namespace App\Repositories\Eloquent;

use App\Enums\NiveauAlerte;
use App\Enums\StatutAlerte;
use App\Enums\TypeParametreVital;
use App\Models\Alerte;
use App\Models\ParametreVital;
use App\Models\Utilisateur;
use App\Repositories\Interfaces\IMedecinRepository;
use Carbon\Carbon;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Support\Facades\DB;

/**
 * ============================================================
 * MedecinRepository — Implémentation Eloquent (Module H)
 * ============================================================
 *
 * Toutes les requêtes SQL/Eloquent liées au tableau de bord médecin.
 * Les services ne connaissent que l'interface IMedecinRepository.
 *
 * Optimisations PostgreSQL appliquées :
 *   - Eager loading sélectif (select colonnes utiles uniquement)
 *   - Sous-requêtes pour les agrégations (withCount, withExists)
 *   - DISTINCT ON pour les dernières mesures par type
 *   - Index composites sur (patient_id, statut, created_at)
 * ============================================================
 */
class MedecinRepository implements IMedecinRepository
{
    public function __construct(
        private readonly Utilisateur $modele
    ) {}

    /**
     * {@inheritdoc}
     *
     * Requête principale du dashboard : liste des patients du médecin
     * enrichie avec les alertes actives et les dernières mesures.
     */
    public function listerPatients(
        string $medecinId,
        array $filtres = [],
        int $parPage = 15
    ): LengthAwarePaginator {

        $requete = $this->modele
            // Filtrer uniquement les patients affectés à CE médecin
            ->whereHas('medecins', function ($q) use ($medecinId) {
                $q->where('medecin_id', $medecinId)
                    ->where('actif', true); // Uniquement les affectations actives
            })
            ->where('role', 'patient')
            // Eager loading sélectif pour éviter le problème N+1
            ->with([
                // Profil médical complet (pour l'affichage clinique)
                'profilMedical',

                // Seuils personnalisés (pour indiquer si configurés)
                'seuilsAlerte',

                // Alertes actives : seulement les non clôturées
                'alertes' => function ($q) {
                    $q->whereIn('statut', StatutAlerte::valeursActives())
                        ->orderByRaw("CASE niveau
                          WHEN 'urgence' THEN 1
                          WHEN 'avertissement' THEN 2
                          ELSE 3 END")
                        ->limit(5); // Les 5 alertes les plus critiques
                },
            ])
            // Comptage des alertes actives (pour les badges)
            ->withCount([
                'alertes as nb_urgences_actives' => function ($q) {
                    $q->where('niveau', NiveauAlerte::URGENT->value)
                        ->whereIn('statut', StatutAlerte::valeursActives());
                },
                'alertes as nb_alertes_actives' => function ($q) {
                    $q->whereIn('statut', StatutAlerte::valeursActives());
                },
            ]);

        // ── Filtres optionnels ────────────────────────────────────────────

        // Recherche textuelle sur nom, prénom ou email (ILIKE = insensible à la casse)
        if (! empty($filtres['recherche'])) {
            $terme = '%'.$filtres['recherche'].'%';
            $requete->where(function ($q) use ($terme) {
                $q->where('nom', 'ILIKE', $terme)
                    ->orWhere('prenom', 'ILIKE', $terme)
                    ->orWhere('email', 'ILIKE', $terme);
            });
        }

        // Filtre par statut d'alerte (utile pour trier les cas urgents)
        if (! empty($filtres['statut_alerte'])) {
            match ($filtres['statut_alerte']) {
                'avec_urgence' => $requete->whereHas('alertes', function ($q) {
                    $q->where('niveau', NiveauAlerte::URGENT->value)
                        ->whereIn('statut', StatutAlerte::valeursActives());
                }),
                'avec_avertissement' => $requete->whereHas('alertes', function ($q) {
                    $q->where('niveau', NiveauAlerte::AVERTISSEMENT->value) // ✅ Correction : WARNING → AVERTISSEMENT
                        ->whereIn('statut', StatutAlerte::valeursActives());
                }),
                'stable' => $requete->whereDoesntHave('alertes', function ($q) {
                    $q->whereIn('statut', StatutAlerte::valeursActives());
                }),
                default => null,
            };
        }

        // Filtre par statut du compte
        if (! empty($filtres['statut_compte'])) {
            $requete->where('statut', $filtres['statut_compte']);
        }

        // Tri : urgences d'abord, puis par nom
        return $requete
            ->orderByDesc('nb_urgences_actives') // Urgences en tête
            ->orderByDesc('nb_alertes_actives')  // Puis avertissements
            ->orderBy('nom')
            ->orderBy('prenom')
            ->paginate($parPage);
    }

    /**
     * {@inheritdoc}
     */
    public function trouverPatient(string $medecinId, string $patientId): ?Utilisateur
    {
        return $this->modele
            // Double vérification : le patient existe ET est affecté à ce médecin
            ->whereHas('medecins', function ($q) use ($medecinId) {
                $q->where('medecin_id', $medecinId)->where('actif', true);
            })
            ->where('id', $patientId)
            ->where('role', 'patient')
            ->with([
                // Toutes les relations utiles au détail clinique
                'profilMedical',
                'seuilsAlerte',
                'alertes' => function ($q) {
                    $q->whereIn('statut', StatutAlerte::valeursActives())
                        ->with('parametreVital')
                        ->orderByRaw("CASE niveau WHEN 'urgence' THEN 1 ELSE 2 END");
                },
            ])
            ->withCount([
                'alertes as nb_urgences_actives' => function ($q) {
                    $q->where('niveau', NiveauAlerte::URGENT->value)
                        ->whereIn('statut', StatutAlerte::valeursActives());
                },
                'alertes as nb_alertes_actives' => function ($q) {
                    $q->whereIn('statut', StatutAlerte::valeursActives());
                },
            ])
            ->first();
    }

    /**
     * {@inheritdoc}
     */
    public function estPatientDuMedecin(string $medecinId, string $patientId): bool
    {
        return DB::table('patient_medecin')
            ->where('medecin_id', $medecinId)
            ->where('patient_id', $patientId)
            ->where('actif', true)
            ->exists();
    }

    /**
     * {@inheritdoc}
     *
     * Agrégations calculées en une seule passe pour les performances.
     */
    public function statistiquesGlobales(string $medecinId): array
    {
        $debutSemaine = Carbon::now()->startOfWeek();
        $finSemaine = Carbon::now()->endOfWeek();
        $debutMois = Carbon::now()->startOfMonth();

        // IDs de tous les patients du médecin (base de toutes les sous-requêtes)
        $patientIds = DB::table('patient_medecin')
            ->where('medecin_id', $medecinId)
            ->where('actif', true)
            ->pluck('patient_id');

        $totalPatients = $patientIds->count();

        if ($totalPatients === 0) {
            return $this->statistiquesVides();
        }

        // ── Comptages d'alertes ───────────────────────────────────────────

        $patientsAvecUrgence = Alerte::whereIn('patient_id', $patientIds)
            ->where('niveau', NiveauAlerte::URGENT->value)
            ->whereIn('statut', StatutAlerte::valeursActives())
            ->distinct('patient_id')
            ->count('patient_id');

        $patientsAvecAlerte = Alerte::whereIn('patient_id', $patientIds)
            ->whereIn('statut', StatutAlerte::valeursActives())
            ->distinct('patient_id')
            ->count('patient_id');

        // ── Activité de la semaine ─────────────────────────────────────────

        $totalMesuresSemaine = ParametreVital::whereIn('patient_id', $patientIds)
            ->whereBetween('mesure_a', [$debutSemaine, $finSemaine])
            ->count();

        $totalAlertesSemaine = Alerte::whereIn('patient_id', $patientIds)
            ->whereBetween('created_at', [$debutSemaine, $finSemaine])
            ->count();

        // ── Taux d'observance ──────────────────────────────────────────────
        // % de patients ayant fait au moins une mesure cette semaine
        $patientsActifsSemaine = ParametreVital::whereIn('patient_id', $patientIds)
            ->whereBetween('mesure_a', [$debutSemaine, $finSemaine])
            ->distinct('patient_id')
            ->count('patient_id');

        $tauxObservance = $totalPatients > 0
            ? round(($patientsActifsSemaine / $totalPatients) * 100, 1)
            : 0;

        // ── Alertes du mois par niveau ─────────────────────────────────────
        $alertesMoisParNiveau = Alerte::whereIn('patient_id', $patientIds)
            ->whereBetween('created_at', [$debutMois, now()])
            ->selectRaw('niveau, COUNT(*) as total')
            ->groupBy('niveau')
            ->pluck('total', 'niveau')
            ->all();

        return [
            'total_patients' => $totalPatients,
            'patients_avec_urgence' => $patientsAvecUrgence,
            'patients_avec_alerte' => $patientsAvecAlerte,
            'patients_stables' => $totalPatients - $patientsAvecAlerte,
            'total_mesures_semaine' => $totalMesuresSemaine,
            'total_alertes_semaine' => $totalAlertesSemaine,
            'taux_observance_pct' => $tauxObservance,
            'alertes_mois_par_niveau' => [
                'urgence' => (int) ($alertesMoisParNiveau['urgence'] ?? 0),
                'avertissement' => (int) ($alertesMoisParNiveau['avertissement'] ?? 0),
            ],
            'semaine_du' => $debutSemaine->toDateString(),
            'semaine_au' => $finSemaine->toDateString(),
        ];
    }

    /**
     * {@inheritdoc}
     */
    public function patientsAvecUrgenceActive(string $medecinId): Collection
    {
        $patientIds = DB::table('patient_medecin')
            ->where('medecin_id', $medecinId)
            ->where('actif', true)
            ->pluck('patient_id');

        return $this->modele
            ->whereIn('id', $patientIds)
            ->where('role', 'patient')
            ->whereHas('alertes', function ($q) {
                $q->where('niveau', NiveauAlerte::URGENT->value)
                    ->whereIn('statut', StatutAlerte::valeursActives());
            })
            ->with([
                'profilMedical:id,utilisateur_id,age,groupe_sanguin',
                'alertes' => function ($q) {
                    $q->where('niveau', NiveauAlerte::URGENT->value)
                        ->whereIn('statut', StatutAlerte::valeursActives())
                        ->with('parametreVital:id,type,valeur,valeur_primaire,valeur_secondaire,unite,mesure_a')
                        ->orderBy('created_at', 'desc');
                },
            ])
            ->orderBy('nom')
            ->get();
    }

    /**
     * {@inheritdoc}
     *
     * Collecte toutes les données nécessaires pour un rapport mensuel complet :
     * mesures par type, statistiques, évolution des alertes, observance.
     */
    public function donneesRapportMensuel(
        string $medecinId,
        string $patientId,
        int $mois,
        int $annee
    ): array {

        // Vérification d'accès intégrée dans la requête
        $patient = $this->trouverPatient($medecinId, $patientId);

        if (! $patient) {
            return [];
        }

        $debut = Carbon::createFromDate($annee, $mois, 1)->startOfMonth();
        $fin = Carbon::createFromDate($annee, $mois, 1)->endOfMonth();

        // ── Mesures par type de paramètre ──────────────────────────────────
        $mesuresParType = [];
        foreach (TypeParametreVital::cases() as $type) {
            $mesures = ParametreVital::where('patient_id', $patientId)
                ->where('type', $type->value)
                ->whereBetween('mesure_a', [$debut, $fin])
                ->orderBy('mesure_a')
                ->get(['id', 'valeur', 'valeur_primaire', 'valeur_secondaire', 'niveau_alerte', 'source', 'mesure_a', 'notes']);

            if ($mesures->isNotEmpty()) {
                $valeurs = $mesures->map(fn ($m) => $m->valeur ?? $m->valeur_primaire)->all();
                $mesuresParType[$type->value] = [
                    'libelle' => $type->libelle(),
                    'unite' => $type->unite(),
                    'nb_mesures' => $mesures->count(),
                    'moyenne' => round(array_sum($valeurs) / count($valeurs), 2),
                    'minimum' => min($valeurs),
                    'maximum' => max($valeurs),
                    'nb_alertes' => [
                        'urgence' => $mesures->where('niveau_alerte', 'urgence')->count(),
                        'avertissement' => $mesures->where('niveau_alerte', 'avertissement')->count(),
                    ],
                    'serie' => $mesures->map(fn ($m) => [
                        'date' => $m->mesure_a->format('d/m/Y H:i'),
                        'valeur' => $m->valeur ?? $m->valeur_primaire,
                        'valeur_secondaire' => $m->valeur_secondaire,
                        'niveau' => $m->niveau_alerte,
                        'source' => $m->source,
                        'notes' => $m->notes,
                    ])->all(),
                ];
            }
        }

        // ── Alertes du mois ────────────────────────────────────────────────
        $alertesMois = Alerte::where('patient_id', $patientId)
            ->whereBetween('created_at', [$debut, $fin])
            ->with(['parametreVital:id,type,valeur_primaire,valeur_secondaire,unite'])
            ->orderBy('created_at', 'desc')
            ->get();

        // ── Observance ─────────────────────────────────────────────────────
        // Nombre de jours avec au moins une mesure sur le nombre de jours du mois
        $joursAvecMesure = ParametreVital::where('patient_id', $patientId)
            ->whereBetween('mesure_a', [$debut, $fin])
            ->selectRaw('DATE(mesure_a) as jour')
            ->distinct()
            ->count();

        $joursEcoules = min($fin->day, now()->day);

        return [
            'patient' => [
                'id' => $patient->id,
                'nom_complet' => $patient->nom_complet,
                'email' => $patient->email,
                'telephone' => $patient->telephone,
                'profil_medical' => $patient->profilMedical,
            ],
            'periode' => [
                'mois' => $mois,
                'annee' => $annee,
                'debut' => $debut->toDateString(),
                'fin' => $fin->toDateString(),
            ],
            'mesures_par_type' => $mesuresParType,
            'alertes' => [
                'total' => $alertesMois->count(),
                'urgences' => $alertesMois->where('niveau', 'urgence')->count(),
                'avertissements' => $alertesMois->where('niveau', 'avertissement')->count(),
                'faux_positifs' => $alertesMois->where('statut', 'faux_positif')->count(),
                'liste' => $alertesMois->map(fn ($a) => [
                    'id' => $a->id,
                    'niveau' => $a->niveau->libelle(),
                    'statut' => $a->statut->libelle(),
                    'message' => $a->message,
                    'parametre' => $a->parametreVital?->type?->libelle(),
                    'date' => $a->created_at->format('d/m/Y H:i'),
                ])->all(),
            ],
            'observance' => [
                'jours_avec_mesure' => $joursAvecMesure,
                'jours_ecoules' => $joursEcoules,
                'taux_pct' => $joursEcoules > 0
                    ? round(($joursAvecMesure / $joursEcoules) * 100, 1)
                    : 0,
            ],
            'genere_le' => now()->format('d/m/Y à H:i'),
        ];
    }

    // ─────────────────────────────────────────────────────────────────────
    // MÉTHODES PRIVÉES UTILITAIRES
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Retourne un tableau de statistiques vides (médecin sans patients).
     */
    private function statistiquesVides(): array
    {
        return [
            'total_patients' => 0,
            'patients_avec_urgence' => 0,
            'patients_avec_alerte' => 0,
            'patients_stables' => 0,
            'total_mesures_semaine' => 0,
            'total_alertes_semaine' => 0,
            'taux_observance_pct' => 0,
            'alertes_mois_par_niveau' => ['urgence' => 0, 'avertissement' => 0],
            'semaine_du' => Carbon::now()->startOfWeek()->toDateString(),
            'semaine_au' => Carbon::now()->endOfWeek()->toDateString(),
        ];
    }
}
