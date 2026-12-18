<?php

namespace App\Http\Requests\ProfilMedical;

use Illuminate\Foundation\Http\FormRequest;

class RequeteMettreAJourProfilMedical extends FormRequest
{
    public function authorize(): bool
    {
        return auth()->check();
    }

    public function rules(): array
    {
        return [
            'groupe_sanguin' => ['nullable', 'string'],
            'sexe' => ['nullable', 'string'],
            'date_naissance' => ['nullable', 'date'],
            'poids_kg' => ['nullable', 'numeric', 'min:0.5', 'max:500'],
            'taille_cm' => ['nullable', 'numeric', 'min:30', 'max:300'],
            'notes_medicales' => ['nullable', 'string', 'max:5000'],
            'medecin_traitant_id' => ['nullable', 'uuid', 'exists:utilisateurs,id'],
            'medecin_traitant_nom' => ['nullable', 'string', 'max:200'],
            'contact_urgence_nom' => ['nullable', 'string', 'max:200'],
            'contact_urgence_tel' => ['nullable', 'string', 'max:20'],
            'contact_urgence_lien' => ['nullable', 'string'],
        ];
    }
}
