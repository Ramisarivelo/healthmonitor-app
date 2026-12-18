<?php

namespace App\Http\Requests\ProfilMedical;

use Illuminate\Foundation\Http\FormRequest;

class RequeteAjouterMedicament extends FormRequest
{
    public function authorize(): bool
    {
        return auth()->check();
    }

    public function rules(): array
    {
        return [
            'nom' => ['required', 'string', 'max:255'],
            'dosage' => ['nullable', 'string'],
            'frequence' => ['nullable', 'string'],
            'date_debut' => ['nullable', 'date'],
            'date_fin' => ['nullable', 'date', 'after:date_debut'],
            'prescripteur' => ['nullable', 'string'],
            'indication' => ['nullable', 'string'],
        ];
    }
}
