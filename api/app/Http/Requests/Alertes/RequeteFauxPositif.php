<?php

namespace App\Http\Requests\Alertes;

use Illuminate\Foundation\Http\FormRequest;

/**
 * RequeteFauxPositif — Signalement d'une mesure erronée.
 * La raison est fortement recommandée (pour l'amélioration continue).
 */
class RequeteFauxPositif extends FormRequest
{
    public function authorize(): bool
    {
        return auth()->check();
    }

    public function rules(): array
    {
        return [
            // Raison recommandée mais non obligatoire (UX : ne pas bloquer le patient)
            'raison' => ['nullable', 'string', 'max:500'],
        ];
    }

    public function messages(): array
    {
        return [
            'raison.max' => 'La raison ne peut pas dépasser 500 caractères.',
        ];
    }
}
