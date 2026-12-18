<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class AllergieResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'substance' => $this->substance,
            'type_allergie' => $this->type_allergie,
            'gravite' => $this->gravite,
            'symptomes' => $this->symptomes,
            'traitement_urgence' => $this->traitement_urgence,
            'porte_bracelet_alerte' => $this->porte_bracelet_alerte,
            'date_decouverte' => $this->date_decouverte?->toDateString(),
            'confirmee_test' => $this->confirmee_test,
            'notes' => $this->notes,
            'created_at' => $this->created_at?->toIso8601String(),
        ];
    }
}
