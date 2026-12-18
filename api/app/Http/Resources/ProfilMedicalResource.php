<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class ProfilMedicalResource extends JsonResource
{
    /**
     * Transform the resource into an array.
     *
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'utilisateur_id' => $this->utilisateur_id,
            'groupe_sanguin' => $this->groupe_sanguin?->value,
            'sexe' => $this->sexe?->value,
            'age' => $this->age,
            'poids_kg' => $this->poids_kg,
            'taille_cm' => $this->taille_cm,
            'notes_medicales' => $this->notes_medicales,
            'medecin_traitant_id' => $this->medecin_traitant_id,
            'date_naissance' => $this->date_naissance?->format('Y-m-d'),
            'lieu_naissance' => $this->lieu_naissance,
            'profession' => $this->profession,
            'situation_familiale' => $this->situation_familiale,
            'contact_urgence_nom' => $this->contact_urgence_nom,
            'contact_urgence_tel' => $this->contact_urgence_tel,
            'contact_urgence_lien' => $this->contact_urgence_lien,
            'medecin_traitant_nom' => $this->medecin_traitant_nom,
            'profil_complet' => $this->profil_complet,

            // Attributs calculés
            'imc' => $this->imc,
            'categorie_imc' => $this->categorie_imc,
            'age_calcule' => $this->age_calcule,
            'est_complet_pour_monitoring' => $this->est_complet_pour_monitoring,
            'resume_medical' => $this->resume_medical,

            // Dates
            'created_at' => $this->created_at?->toIso8601String(),
            'updated_at' => $this->updated_at?->toIso8601String(),

            // Relations
            'maladies_chroniques' => $this->whenLoaded('maladiesChroniques'),
            'medicaments' => $this->whenLoaded('medicaments'),
            'allergies' => $this->whenLoaded('allergies'),
        ];
    }
}
