<?php

namespace App\Http\Resources\Medecin;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * ============================================================
 * PatientDetailResource — Vue clinique complète d'un patient
 * ============================================================
 *
 * Format JSON riche pour l'écran de détail patient du médecin.
 * Contient : identité + profil + alertes + mesures + seuils.
 *
 * Ce Resource enrichit la réponse sans exposer de données
 * sensibles non nécessaires (mot de passe, tokens…).
 * ============================================================
 */
class PatientDetailResource extends JsonResource
{
    /**
     * Données contextuelles supplémentaires (statistiques calculées).
     * Injectées via ->additional(['stats' => ...]) dans le contrôleur.
     */
    public function toArray(Request $request): array
    {
        return [
            // ── Identité complète ─────────────────────────────────────────
            'id' => $this->id,
            'nom_complet' => $this->nom_complet,
            'nom' => $this->nom,
            'prenom' => $this->prenom,
            'email' => $this->email,
            'telephone' => $this->telephone,
            'photo_profil' => $this->photo_profil,
            'statut' => $this->statut->value,
            'inscrit_le' => $this->created_at?->toDateString(),

            // ── Profil médical complet ────────────────────────────────────
            'profil_medical' => $this->when(
                $this->relationLoaded('profilMedical') && $this->profilMedical,
                fn () => [
                    'id' => $this->profilMedical->id,
                    'age' => $this->profilMedical->age,
                    'sexe' => $this->profilMedical->sexe,
                    'groupe_sanguin' => $this->profilMedical->groupe_sanguin,
                    'poids_kg' => $this->profilMedical->poids_kg,
                    'taille_cm' => $this->profilMedical->taille_cm,
                    'imc' => $this->profilMedical->imc,
                    'maladies_chroniques' => $this->profilMedical->maladies_chroniques ?? [],
                    'medicaments' => $this->profilMedical->medicaments ?? [],
                    'allergies' => $this->profilMedical->allergies ?? [],
                    'notes_medicales' => $this->profilMedical->notes_medicales,
                ]
            ),

            // ── Compteurs d'alertes (badges) ──────────────────────────────
            'compteurs_alertes' => [
                'urgences' => $this->nb_urgences_actives ?? 0,
                'total_actives' => $this->nb_alertes_actives ?? 0,
                'statut_visuel' => ($this->nb_urgences_actives ?? 0) > 0
                    ? 'urgence'
                    : (($this->nb_alertes_actives ?? 0) > 0 ? 'avertissement' : 'stable'),
            ],

            // ── Alertes actives triées par criticité ──────────────────────
            'alertes_actives' => $this->when(
                $this->relationLoaded('alertes'),
                fn () => $this->alertes->map(fn ($a) => [
                    'id' => $a->id,
                    'niveau' => $a->niveau->value,
                    'niveau_libelle' => $a->niveau->libelle(),
                    'couleur' => $a->niveau->couleur(),
                    'statut' => $a->statut->value,
                    'message' => $a->message,
                    'parametre_type' => $a->parametreVital?->type?->libelle(),
                    'parametre_valeur' => $a->parametreVital?->valeur_formatee,
                    'generee_a' => $a->created_at?->toIso8601String(),
                    'minutes_ecoulees' => $a->minutes_ecoulees,
                ])
            ),

            // ── Seuils personnalisés configurés ───────────────────────────
            'seuils_alerte' => $this->when(
                $this->relationLoaded('seuilsAlerte'),
                fn () => $this->seuilsAlerte->map(fn ($s) => [
                    'type' => $s->type->value,
                    'type_libelle' => $s->type->libelle(),
                    'unite' => $s->type->unite(),
                    'min_urgence_primaire' => $s->min_urgence_primaire,
                    'min_normal_primaire' => $s->min_normal_primaire,
                    'max_normal_primaire' => $s->max_normal_primaire,
                    'max_urgence_primaire' => $s->max_urgence_primaire,
                    'min_urgence_secondaire' => $s->min_urgence_secondaire,
                    'min_normal_secondaire' => $s->min_normal_secondaire,
                    'max_normal_secondaire' => $s->max_normal_secondaire,
                    'max_urgence_secondaire' => $s->max_urgence_secondaire,
                    'notes_medecin' => $s->notes_medecin,
                    'configure_le' => $s->updated_at?->toDateString(),
                ])
            ),
        ];
    }
}
