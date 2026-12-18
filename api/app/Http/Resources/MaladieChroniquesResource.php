<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class MaladieChroniquesResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'nom' => $this->nom,
            'code_cim10' => $this->code_cim10,
            'description' => $this->description,
            'date_diagnostic' => $this->date_diagnostic?->toDateString(),
            'actif' => $this->actif,
            'medecin_diagnostiqueur' => $this->medecin_diagnostiqueur,
            'notes' => $this->notes,
            'severite' => $this->severite,
            'sous_controle' => $this->sous_controle,
            'created_at' => $this->created_at?->toIso8601String(),
        ];
    }
}
