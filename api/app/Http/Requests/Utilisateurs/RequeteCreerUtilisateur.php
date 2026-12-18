<?php

namespace App\Http\Requests\Utilisateurs;

use App\Enums\RoleUtilisateur;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rules\Password;

class RequeteCreerUtilisateur extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user()?->aLaRole(RoleUtilisateur::ADMIN) ?? false;
    }

    public function rules(): array
    {
        return [
            'nom' => ['required', 'string', 'max:100'],
            'prenom' => ['required', 'string', 'max:100'],
            'email' => ['required', 'email', 'max:255', 'unique:utilisateurs,email'],
            'mot_de_passe' => ['required', Password::min(8)->letters()->numbers()],
            'telephone' => ['nullable', 'string', 'max:20'],
            'role' => ['required', 'string', 'in:'.implode(',', RoleUtilisateur::valeurs())],
        ];
    }

    public function messages(): array
    {
        return [
            'email.unique' => 'Cette adresse email est deja utilisee.',
            'role.required' => 'Le role est obligatoire.',
            'role.in' => 'Le role doit etre : '.implode(', ', RoleUtilisateur::valeurs()),
        ];
    }
}
