<?php

namespace App\Http\Requests\ProfilMedical;

use Illuminate\Foundation\Http\FormRequest;

class RequeteMettreAJourMaladie extends FormRequest
{
    public function authorize(): bool
    {
        return auth()->check();
    }

    public function rules(): array
    {
        return [
            'nom' => ['sometimes', 'string', 'max:255'],
            'code_cim10' => ['nullable', 'string', 'max:20'],
            'description' => ['nullable', 'string'],
            'date_diagnostic' => ['nullable', 'date'],
            'medecin_diagnostiqueur' => ['nullable', 'string'],
            'notes' => ['nullable', 'string'],
            'severite' => ['nullable', 'in:legere,moderee,severe'],
        ];
    }
}
