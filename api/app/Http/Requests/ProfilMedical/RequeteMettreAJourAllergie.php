<?php

namespace App\Http\Requests\ProfilMedical;

use Illuminate\Foundation\Http\FormRequest;

class RequeteMettreAJourAllergie extends FormRequest
{
    public function authorize(): bool
    {
        return auth()->check();
    }

    public function rules(): array
    {
        return [
            'substance' => ['sometimes', 'string', 'max:255'],
            'type_allergie' => ['sometimes', 'string'],
            'gravite' => ['sometimes', 'string'],
            'symptomes' => ['nullable', 'string'],
            'traitement_urgence' => ['nullable', 'string'],
            'porte_bracelet_alerte' => ['boolean'],
            'date_decouverte' => ['nullable', 'date'],
            'confirmee_test' => ['boolean'],
            'notes' => ['nullable', 'string'],
        ];
    }
}
