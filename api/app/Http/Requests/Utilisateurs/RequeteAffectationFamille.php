<?php

namespace App\Http\Requests\Utilisateurs;

use App\Enums\RoleUtilisateur;
use Illuminate\Foundation\Http\FormRequest;

class RequeteAffectationFamille extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user()?->aLaRole(RoleUtilisateur::ADMIN) || $this->user()?->aLaRole(RoleUtilisateur::PATIENT) ?? false;
    }

    public function rules(): array
    {
        return [
            'nom' => ['required', 'string'],
            'prenom' => ['required', 'string'],
            'lien_parente' => ['required', 'string', 'in:parent,enfant,conjoint,fratrie,ami,autre'],
        ];
    }

    public function messages(): array
    {
        return [
            'nom.required' => 'Le nom du proche est obligatoire.',
            'prenom.required' => 'Le prénom du proche est obligatoire.',
            'lien_parente.required' => 'Le lien de parente est obligatoire.',
            'lien_parente.in' => 'Lien de parente invalide.',
        ];
    }
}
