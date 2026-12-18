<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class RecommandationResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'patient_id' => $this->patient_id,
            'medecin_id' => $this->medecin_id,
            'titre' => $this->titre,
            'description' => $this->description,

            'type' => [
                'valeur' => $this->type,
                'libelle' => $this->type_label,
            ],
            'priorite' => [
                'valeur' => $this->priorite,
                'libelle' => $this->priorite_label,
                'est_urgente' => $this->est_urgente,
            ],
            'statut' => [
                'valeur' => $this->statut,
                'libelle' => $this->statut_label,
                'est_active' => $this->est_active,
            ],

            'date_recommandation' => $this->date_recommandation?->toDateString(),
            'date_echeance' => $this->date_echeance?->toDateString(),
            'jours_restants' => $this->jours_restants,
            'est_expiree' => $this->est_expiree,

            'notes' => $this->notes,
            'motif_refus' => $this->motif_refus,

            'vue_a' => $this->vue_a?->toIso8601String(),
            'acceptee_a' => $this->acceptee_a?->toIso8601String(),
            'refusee_a' => $this->refusee_a?->toIso8601String(),
            'realisee_a' => $this->realisee_a?->toIso8601String(),

            'medecin' => $this->whenLoaded('medecin', fn () => [
                'id' => $this->medecin->id,
                'nom_complet' => $this->medecin->nom_complet,
                'email' => $this->medecin->email,
            ]),

            'patient' => $this->whenLoaded('patient', fn () => [
                'id' => $this->patient->id,
                'nom_complet' => $this->patient->nom_complet,
                'email' => $this->patient->email,
            ]),

            'creee_a' => $this->created_at?->toIso8601String(),
            'modifiee_a' => $this->updated_at?->toIso8601String(),
        ];
    }
}
