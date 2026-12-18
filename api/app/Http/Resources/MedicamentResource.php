<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class MedicamentResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'nom' => $this->nom,
            'dosage' => $this->dosage,
            'frequence' => $this->frequence,
            'voie_administration' => $this->voie_administration,
            'date_debut' => $this->date_debut?->toDateString(),
            'date_fin' => $this->date_fin?->toDateString(),
            'actif' => $this->actif,
            'prescripteur' => $this->prescripteur,
            'indication' => $this->indication,
            'effets_secondaires' => $this->effets_secondaires,
            'notes' => $this->notes,
            'code_atc' => $this->code_atc,
            'est_sans_ordonnance' => $this->est_sans_ordonnance,
            'created_at' => $this->created_at?->toIso8601String(),
        ];
    }
}
