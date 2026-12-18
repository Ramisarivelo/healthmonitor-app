<?php

namespace App\Http\Resources\Medecin;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * ============================================================
 * PatientCardResource — Carte résumée d'un patient
 * ============================================================
 *
 * Transformateur JSON pour la liste des patients du médecin.
 * Expose uniquement les informations nécessaires à la liste :
 *   - Identité
 *   - Statut d'alerte (badges Flutter)
 *   - Profil médical résumé
 *   - Date de dernière mesure
 *
 * Principe Clean Architecture :
 *   Le modèle Utilisateur reste inchangé.
 *   Le format API est défini ici, découplé du modèle.
 * ============================================================
 */
class PatientCardResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            // ── Identité ─────────────────────────────────────────────────
            'id' => $this->id,
            'nom' => $this->nom,
            'prenom' => $this->prenom,
            'nom_complet' => $this->nom_complet,  // Accesseur du modèle
            'email' => $this->email,
            'telephone' => $this->telephone,
            'photo_profil' => $this->photo_profil,
            'statut' => [
                'valeur' => $this->statut->value,
                'libelle' => $this->statut->libelle ?? $this->statut->value,
            ],

            // ── Statut d'alerte (badges Flutter) ─────────────────────────
            // nb_urgences_actives et nb_alertes_actives sont injectés
            // via withCount() dans MedecinRepository::listerPatients()
            'alertes' => [
                'nb_urgences' => $this->nb_urgences_actives ?? 0,
                'nb_actives' => $this->nb_alertes_actives ?? 0,
                'statut_visuel' => $this->determinerStatutVisuel(),
                // Couleur pour le bandeau Flutter
                'couleur_statut' => $this->getCouleurStatut(),
            ],

            // ── Alertes actives (les plus critiques) ──────────────────────
            'alertes_actives' => $this->when(
                $this->relationLoaded('alertes'),
                fn () => $this->alertes->map(fn ($a) => [
                    'id' => $a->id,
                    'niveau' => $a->niveau->value,
                    'libelle' => $a->niveau->libelle(),
                    'couleur' => $a->niveau->couleur(),
                    'message' => $a->message,
                    'date' => $a->created_at->toIso8601String(),
                ])
            ),

            // ── Profil médical résumé ─────────────────────────────────────
            'profil_medical' => $this->when(
                $this->relationLoaded('profilMedical') && $this->profilMedical,
                fn () => [
                    'age' => $this->profilMedical->age,
                    'sexe' => $this->profilMedical->sexe,
                    'groupe_sanguin' => $this->profilMedical->groupe_sanguin,
                    'maladies_chroniques' => $this->profilMedical->maladies_chroniques,
                    'medicaments' => $this->profilMedical->medicaments,
                    'imc' => $this->profilMedical->imc,
                ]
            ),

            // ── Seuils configurés ─────────────────────────────────────────
            'a_seuils_personnalises' => $this->when(
                $this->relationLoaded('seuilsAlerte'),
                fn () => $this->seuilsAlerte->isNotEmpty()
            ),

            // ── Dates ─────────────────────────────────────────────────────
            'inscrit_le' => $this->created_at?->toDateString(),
        ];
    }

    /**
     * Détermine le statut visuel global du patient pour Flutter.
     * Basé sur les alertes actives.
     */
    private function determinerStatutVisuel(): string
    {
        $urgences = $this->nb_urgences_actives ?? 0;
        $actives = $this->nb_alertes_actives ?? 0;

        if ($urgences > 0) {
            return 'urgence';
        }
        if ($actives > 0) {
            return 'avertissement';
        }

        return 'stable';
    }

    /**
     * Couleur hexadécimale pour le bandeau de statut Flutter.
     */
    private function getCouleurStatut(): string
    {
        return match ($this->determinerStatutVisuel()) {
            'urgence' => '#F44336',  // Rouge
            'avertissement' => '#FF9800',  // Orange
            default => '#4CAF50',  // Vert
        };
    }
}
