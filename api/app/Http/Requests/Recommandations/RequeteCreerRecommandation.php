<?php

namespace App\Http\Requests\Recommandations;

use App\Models\Recommandation;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class RequeteCreerRecommandation extends FormRequest
{
    public function authorize(): bool
    {
        return auth()->check();
    }

    public function rules(): array
    {
        return [
            'patient_id' => ['required', 'uuid', 'exists:utilisateurs,id'],
            'titre' => ['required', 'string', 'max:255'],
            'description' => ['required', 'string'],
            'type' => ['nullable', 'string', Rule::in(Recommandation::types())],
            'priorite' => ['nullable', 'string', Rule::in(Recommandation::priorites())],
            'date_recommandation' => ['nullable', 'date'],
            'date_echeance' => ['nullable', 'date', 'after_or_equal:date_recommandation'],
            'notes' => ['nullable', 'string', 'max:500'],
        ];
    }

    public function messages(): array
    {
        return [
            'patient_id.required' => 'Le patient est requis.',
            'titre.required' => 'Le titre est obligatoire.',
            'description.required' => 'La description est obligatoire.',
            'type.in' => 'Type invalide.',
            'priorite.in' => 'Priorité invalide.',
            'date_echeance.after_or_equal' => 'La date d\'échéance doit être après la date de recommandation.',
        ];
    }
}
