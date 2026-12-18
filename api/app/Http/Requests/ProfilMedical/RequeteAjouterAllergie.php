<?php

namespace App\Http\Requests\ProfilMedical;

use Illuminate\Foundation\Http\FormRequest;

class RequeteAjouterAllergie extends FormRequest
{
    public function authorize(): bool
    {
        return auth()->check();
    }

    public function rules(): array
    {
        return [
            'substance' => ['required', 'string', 'max:255'],
            'type_allergie' => ['required', 'string'],
            'gravite' => ['required', 'string'],
            'symptomes' => ['nullable', 'string'],
            'traitement_urgence' => ['nullable', 'string'],
            'porte_bracelet_alerte' => ['boolean'],
            'date_decouverte' => ['nullable', 'date'],
            'confirmee_test' => ['boolean'],
            'notes' => ['nullable', 'string'],
        ];
    }
}
