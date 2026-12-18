<?php

namespace App\Http\Requests\ProfilMedical;

use Illuminate\Foundation\Http\FormRequest;

class RequeteMettreAJourMedicament extends FormRequest
{
    public function authorize(): bool
    {
        return auth()->check();
    }

    public function rules(): array
    {
        return [
            'nom' => ['sometimes', 'string', 'max:255'],
            'dosage' => ['nullable', 'string'],
            'frequence' => ['nullable', 'string'],
            'date_debut' => ['nullable', 'date'],
            'date_fin' => ['nullable', 'date', 'after:date_debut'],
            'prescripteur' => ['nullable', 'string'],
            'indication' => ['nullable', 'string'],
        ];
    }
}
