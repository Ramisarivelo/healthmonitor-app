<?php

namespace App\Http\Requests\Utilisateurs;

use App\Enums\RoleUtilisateur;
use Illuminate\Foundation\Http\FormRequest;

class RequeteMettreAJourUtilisateur extends FormRequest
{
    public function authorize(): bool
    {
        $idCible = $this->route('id');

        return $this->user()?->id === $idCible
            || $this->user()?->aLaRole(RoleUtilisateur::ADMIN);
    }

    public function rules(): array
    {
        $idCible = $this->route('id');

        return [
            'nom' => ['sometimes', 'required', 'string', 'max:100'],
            'prenom' => ['sometimes', 'required', 'string', 'max:100'],
            'email' => ['sometimes', 'required', 'email', 'max:255', 'unique:utilisateurs,email,'.$idCible],
            'telephone' => ['sometimes', 'nullable', 'string', 'max:20'],
            'photo_profil' => ['sometimes', 'nullable', 'string', 'max:500'],
        ];
    }
}
