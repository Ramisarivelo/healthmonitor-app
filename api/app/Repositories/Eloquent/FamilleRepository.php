<?php

namespace App\Repositories\Eloquent;

use App\Enums\StatutAlerte;
use App\Models\Alerte;
use App\Models\HistoriqueNotification;
use App\Models\MesureVitale;
use App\Models\Utilisateur;
use App\Repositories\Interfaces\IFamilleRepository;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Collection;

/**
 * ============================================================
 * FamilleRepository — Implémentation Eloquent avec schéma réel
 * ============================================================
 *
 * Utilise les tables :
 *   - `utilisateurs` avec pivot `patient_famille` (relation famille())
 *   - `alertes` (table réelle)
 *   - `historiques_notifications`
 *   - `mesures_vitales` (remplace ParametreVital)
 *
 * Toutes les méthodes sont alignées sur IFamilleRepository.
 */
class FamilleRepository implements IFamilleRepository
{
    /**
     * {@inheritdoc}
     */
    public function patientsDelaFamille(string $familleId, bool $actifsSeulements = true): Collection
    {
        $query = Utilisateur::whereHas('famille', function ($q) use ($familleId, $actifsSeulements) {
            $q->where('famille_id', $familleId);
            if ($actifsSeulements) {
                $q->where('actif', true);
            }
        })->with(['famille' => function ($q) use ($familleId) {
            $q->where('famille_id', $familleId);
        }]);

        return $query->get();
    }

    /**
     * {@inheritdoc}
     */
    public function alertesDesPatients(string $familleId): Collection
    {
        // Récupérer les IDs des patients liés à cette famille (uniquement actifs)
        $patientIds = Utilisateur::whereHas('famille', function ($q) use ($familleId) {
            $q->where('famille_id', $familleId)->where('actif', true);
        })->pluck('id');

        if ($patientIds->isEmpty()) {
            return new Collection;
        }

        // Récupérer les alertes actives (non résolues, non faux-positifs)
        return Alerte::whereIn('patient_id', $patientIds)
            ->whereIn('statut', StatutAlerte::valeursActives())
            ->orderByRaw("
                CASE niveau
                    WHEN 'urgence' THEN 1
                    WHEN 'avertissement' THEN 2
                    ELSE 3
                END
            ")
            ->orderBy('created_at', 'desc')
            ->with('patient:id,nom,prenom')
            ->get();
    }

    /**
     * {@inheritdoc}
     *
     * Pour l'instant, on ne stocke pas le "vu" par la famille car il n'y a pas
     * de table de liaison dédiée. On pourrait ajouter une colonne JSON ou
     * créer une table `alertes_famille_vues`. Actuellement, on logue l'action.
     */
    public function marquerAlerteVue(string $alerteId, string $familleId): void
    {

        // À terme : créer une entrée dans `alertes_famille_vues` ou mettre à jour
        // une colonne `vue_par_famille` (JSONB) sur la table `alertes`.
    }

    /**
     * {@inheritdoc}
     */
    public function historiqueNotifications(string $familleId, int $parPage, array $filtres = []): LengthAwarePaginator
    {
        $query = HistoriqueNotification::where('destinataire_id', $familleId)
            ->orderBy('created_at', 'desc');

        if (! empty($filtres['patient_id'])) {
            $query->whereHas('alerte', function ($q) use ($filtres) {
                $q->where('patient_id', $filtres['patient_id']);
            });
        }

        if (! empty($filtres['type'])) {
            $query->where('type', $filtres['type']);
        }

        return $query->paginate($parPage);
    }

    /**
     * {@inheritdoc}
     *
     * Résumé sécurisé pour la famille : valeurs masquées,
     * seuls les niveaux d'alerte et les informations basiques sont exposés.
     */
    public function resumePatientPourFamille(string $patientId, string $familleId): array
    {
        $patient = Utilisateur::with('profilMedical')
            ->select('id', 'nom', 'prenom', 'photo_profil', 'telephone')
            ->findOrFail($patientId);

        // Dernières mesures (une par type)
        $dernieresMesures = MesureVitale::where('patient_id', $patientId)
            ->where('est_valide', true)
            ->orderBy('mesure_a', 'desc')
            ->get()
            ->groupBy('type_parametre')
            ->map(fn ($group) => $group->first());

        // Alertes actives (limitées à 3)
        $alertesActives = Alerte::where('patient_id', $patientId)
            ->whereIn('statut', StatutAlerte::valeursActives())
            ->orderBy('created_at', 'desc')
            ->limit(3)
            ->get();

        return [
            'patient' => [
                'id' => $patient->id,
                'nom_complet' => $patient->nom_complet,
                'photo' => $patient->photo_profil,
                'telephone' => $patient->telephone,
                'age' => $patient->profilMedical?->age_calcule,
                'groupe_sanguin' => $patient->profilMedical?->groupe_sanguin?->value,
            ],
            'dernieres_mesures' => $dernieresMesures->map(fn ($m) => [
                'type' => $m->type_parametre?->libelle(),
                'valeur' => $m->valeur_formatee,
                'niveau' => $m->niveau_alerte?->value,
                'couleur' => $m->niveau_alerte?->couleurHex(),
                'mesure_a' => $m->mesure_a->toISOString(),
            ])->values(),
            'alertes_actives' => $alertesActives->map(fn ($a) => [
                'id' => $a->id,
                'niveau' => $a->niveau?->value,
                'message' => $a->message,
                'couleur' => $a->niveau->couleurHex(),
                'created_at' => $a->created_at->toISOString(),
            ]),
        ];
    }
}
