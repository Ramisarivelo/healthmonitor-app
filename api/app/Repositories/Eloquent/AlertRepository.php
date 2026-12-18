<?php

namespace App\Repositories\Eloquent;

use App\Enums\NiveauAlerte;
use App\Enums\StatutAlerte;
use App\Models\Alerte;
use App\Repositories\Interfaces\IAlertRepository;
use Carbon\Carbon;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Collection;

/**
 * ============================================================
 * AlertRepository — Implémentation Eloquent
 * ============================================================
 *
 * Contient toutes les requêtes SQL/Eloquent du module Alertes.
 * Les services ne connaissent que l'interface (IAlertRepository).
 *
 * Optimisations PostgreSQL :
 *   - Eager loading systématique (évite le problème N+1)
 *   - Index composites sur (patient_id, statut, niveau, created_at)
 *   - ORDER BY CASE pour le tri par priorité (URGENCE > AVERTISSEMENT)
 *
 * ✅ CORRECTION : NiveauAlerte::WARNING → NiveauAlerte::AVERTISSEMENT
 * ============================================================
 */
class AlertRepository implements IAlertRepository
{
    public function __construct(
        private readonly Alerte $modele
    ) {}

    /**
     * {@inheritdoc}
     */
    public function creer(array $donnees): Alerte
    {
        return $this->modele->create($donnees);
    }

    /**
     * {@inheritdoc}
     * Charge les relations utiles pour l'affichage complet d'une alerte.
     */
    public function trouverParId(string $id): ?Alerte
    {
        return $this->modele
            ->with([
                'patient:id,nom,prenom,email,telephone',  // Infos du patient
                'parametreVital',                          // Mesure déclenchante
                'acquitteePar:id,nom,prenom,role',         // Qui a acquitté
                'resoleuPar:id,nom,prenom,role',           // Qui a clôturé
                'historiquesNotification.destinataire:id,nom,prenom', // Notifications
            ])
            ->find($id);
    }

    /**
     * {@inheritdoc}
     */
    public function mettreAJour(string $id, array $donnees): Alerte
    {
        $alerte = $this->modele->findOrFail($id);
        $alerte->update($donnees);

        return $alerte->refresh();
    }

    /**
     * {@inheritdoc}
     *
     * Tri par priorité :
     *   1. URGENCE en premier
     *   2. AVERTISSEMENT ensuite
     *   3. Au sein d'un même niveau : les plus récentes d'abord
     */
    public function alertesActives(string $patientId): Collection
    {
        return $this->modele
            ->where('patient_id', $patientId)
            ->whereIn('statut', StatutAlerte::valeursActives())
            ->with(['parametreVital', 'acquitteePar:id,nom,prenom'])
            // Tri : URGENCE (poids=2) > AVERTISSEMENT (poids=1) > NORMAL (poids=0)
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

    /**
     * {@inheritdoc}
     *
     * Supporte les filtres :
     *   - niveau    : 'avertissement' | 'urgence'
     *   - statut    : 'generee' | 'envoyee' | 'acquittee' | 'resolue' | 'faux_positif'
     *   - date_debut / date_fin : plage temporelle
     */
    public function historique(
        string $patientId,
        array $filtres = [],
        int $parPage = 15
    ): LengthAwarePaginator {

        $requete = $this->modele
            ->where('patient_id', $patientId)
            ->with(['parametreVital', 'acquitteePar:id,nom,prenom', 'resoleuPar:id,nom,prenom']);

        // Filtre par niveau d'alerte
        if (! empty($filtres['niveau'])) {
            $requete->where('niveau', $filtres['niveau']);
        }

        // Filtre par statut (actives, résolues, faux positifs…)
        if (! empty($filtres['statut'])) {
            $requete->where('statut', $filtres['statut']);
        }

        // Filtre par plage de dates
        if (! empty($filtres['date_debut'])) {
            $requete->where('created_at', '>=', Carbon::parse($filtres['date_debut'])->startOfDay());
        }
        if (! empty($filtres['date_fin'])) {
            $requete->where('created_at', '<=', Carbon::parse($filtres['date_fin'])->endOfDay());
        }

        // Alertes actives uniquement (flag)
        if (! empty($filtres['actives_seulement'])) {
            $requete->whereIn('statut', StatutAlerte::valeursActives());
        }

        return $requete->orderBy('created_at', 'desc')->paginate($parPage);
    }

    /**
     * {@inheritdoc}
     *
     * Requête utilisée par le scheduler toutes les 5 minutes.
     * Cible : alertes URGENCE envoyées depuis >= N minutes, non acquittées.
     */
    public function alertesNonAcquitteesDepuis(int $depuisMinutes): Collection
    {
        $seuilTemps = now()->subMinutes($depuisMinutes);

        return $this->modele
            ->where('statut', StatutAlerte::ENVOYEE->value)
            ->where('niveau', NiveauAlerte::URGENT->value) // Ré-escalade pour URGENCE uniquement
            ->where('created_at', '<=', $seuilTemps)        // Créée depuis N minutes
            ->with(['patient:id,nom,prenom,email,telephone', 'parametreVital'])
            ->get();
    }

    /**
     * {@inheritdoc}
     *
     * Permet au médecin de voir en un coup d'œil toutes les urgences
     * actives parmi ses patients affectés.
     */
    public function urgencesActivesPourMedecin(string $medecinId): Collection
    {
        return $this->modele
            ->whereIn('statut', StatutAlerte::valeursActives())
            ->where('niveau', NiveauAlerte::URGENT->value)
            // Jointure avec la table pivot patient_medecin pour filtrer
            // uniquement les patients du médecin connecté
            ->whereHas('patient', function ($q) use ($medecinId) {
                $q->whereHas('medecins', function ($q2) use ($medecinId) {
                    $q2->where('medecin_id', $medecinId)->where('actif', true);
                });
            })
            ->with(['patient:id,nom,prenom,telephone', 'parametreVital'])
            ->orderBy('created_at', 'desc')
            ->get();
    }

    /**
     * {@inheritdoc}
     */
    public function compterAlertesActives(string $patientId): array
    {
        $counts = $this->modele
            ->where('patient_id', $patientId)
            ->whereIn('statut', StatutAlerte::valeursActives())
            ->selectRaw('niveau, COUNT(*) as total')
            ->groupBy('niveau')
            ->pluck('total', 'niveau')
            ->all();

        return [
            'urgence' => (int) ($counts[NiveauAlerte::URGENT->value] ?? 0),
            'avertissement' => (int) ($counts[NiveauAlerte::AVERTISSEMENT->value] ?? 0), // ✅ CORRECTION
            'total' => array_sum($counts),
        ];
    }

    /**
     * {@inheritdoc}
     *
     * Appelé par ParametreVitalService quand une mesure normale
     * est enregistrée pour un paramètre → auto-résolution des alertes actives.
     */
    public function resoudreAlertesParParametre(string $patientId, string $typeParametre): int
    {
        // Récupère les IDs des alertes actives liées aux mesures de ce type
        $alertesIds = $this->modele
            ->where('patient_id', $patientId)
            ->whereIn('statut', StatutAlerte::valeursActives())
            ->whereHas('parametreVital', function ($q) use ($typeParametre) {
                $q->where('type', $typeParametre);
            })
            ->pluck('id');

        if ($alertesIds->isEmpty()) {
            return 0;
        }

        // Résolution automatique (sans résolveur humain = résolution système)
        $nombre = $this->modele
            ->whereIn('id', $alertesIds)
            ->update([
                'statut' => StatutAlerte::RESOLUE->value,
                'resolue_a' => now(),
                'note_resolution' => 'Résolution automatique : mesure revenue à la normale.',
            ]);

        return $nombre;
    }

    /**
     * {@inheritdoc}
     *
     * Tableau de bord administrateur : vue globale du système d'alertes.
     */
    public function statistiquesGlobales(): array
    {
        // Comptage par statut
        $parStatut = $this->modele
            ->selectRaw('statut, COUNT(*) as total')
            ->groupBy('statut')
            ->pluck('total', 'statut')
            ->all();

        // Comptage par niveau (toutes alertes confondues)
        $parNiveau = $this->modele
            ->selectRaw('niveau, COUNT(*) as total')
            ->whereIn('statut', StatutAlerte::valeursActives())
            ->groupBy('niveau')
            ->pluck('total', 'niveau')
            ->all();

        // Alertes des dernières 24 heures
        $dernieres24h = $this->modele
            ->where('created_at', '>=', now()->subDay())
            ->count();

        // Taux de faux positifs (sur les alertes clôturées)
        $totalClotures = $this->modele->whereIn('statut', [StatutAlerte::RESOLUE->value, StatutAlerte::FAUX_POSITIF->value])->count();
        $totalFauxPos = $this->modele->where('statut', StatutAlerte::FAUX_POSITIF->value)->count();

        return [
            'par_statut' => $parStatut,
            'actives_par_niveau' => $parNiveau,
            'total_actives' => array_sum(array_intersect_key($parStatut, array_flip(StatutAlerte::valeursActives()))),
            'alertes_24h' => $dernieres24h,
            'taux_faux_positifs' => $totalClotures > 0
                ? round(($totalFauxPos / $totalClotures) * 100, 2)
                : 0,
        ];
    }
}
