<?php

namespace App\Http\Resources;

use App\Enums\NiveauAlerte;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class AlerteFamilleResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $patient = $this->whenLoaded('patient');

        // --- CORRECTION : Extraction robuste du niveau d'alerte ---
        $niveau = $this->niveau;
        $niveauValeur = 'normal'; // Valeur par défaut
        if ($niveau instanceof NiveauAlerte) {
            $niveauValeur = $niveau->value;
        } elseif (is_string($niveau) && in_array($niveau, ['normal', 'avertissement', 'urgence'])) {
            $niveauValeur = $niveau;
        }
        // --- FIN DE LA CORRECTION ---

        return [
            'id' => $this->id,
            'patient_id' => $this->patient_id,
            'patient_nom' => $patient
                ? ($patient->nom_complet ?? 'Inconnu')
                : ($this->patient_nom ?? 'Patient inconnu'),
            'type' => $niveauValeur, // Utilise la valeur sécurisée
            'message' => $this->message ?? 'Alerte',
            'created_at' => $this->created_at?->toIso8601String(),
            'vue' => false,
        ];
    }
}
