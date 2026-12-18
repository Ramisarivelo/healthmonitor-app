<?php

namespace App\Http\Requests\Alertes;

use Illuminate\Foundation\Http\FormRequest;

/**
 * RequeteResoudreAlerte — Clôture d'une alerte.
 * Une note optionnelle peut accompagner la clôture.
 */
class RequeteResoudreAlerte extends FormRequest
{
    public function authorize(): bool
    {
        return auth()->check();
    }

    public function rules(): array
    {
        return [
            'note' => ['nullable', 'string', 'max:500'],
        ];
    }

    public function messages(): array
    {
        return [
            'note.max' => 'La note de clôture ne peut pas dépasser 500 caractères.',
        ];
    }
}
