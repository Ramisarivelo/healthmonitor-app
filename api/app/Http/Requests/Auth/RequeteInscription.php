<?php

namespace App\Http\Requests\Auth;

use App\Enums\RoleUtilisateur;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rules\Password;

/**
 * RequeteInscription — Validation de la demande d'inscription.
 *
 * CORRECTIF SÉCURITÉ : Le rôle est limité à patient/famille uniquement.
 * Les médecins et admins sont créés par l'administrateur via RequeteCreerUtilisateur.
 */
class RequeteInscription extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'nom' => ['required', 'string', 'max:100'],
            'prenom' => ['required', 'string', 'max:100'],
            'email' => ['required', app()->environment('testing') ? 'email:rfc' : 'email:rfc,dns', 'max:255', 'unique:utilisateurs,email'],
            'mot_de_passe' => [
                'required',
                'confirmed',
                Password::min(8)->letters()->mixedCase()->numbers()->symbols(),
            ],
            'telephone' => ['nullable', 'string', 'max:20'],
            'role' => ['nullable', 'string', 'in:'.implode(',', [
                RoleUtilisateur::PATIENT->value,
                RoleUtilisateur::FAMILLE->value,
            ])],
        ];
    }

    public function messages(): array
    {
        return [
            'nom.required' => 'Le nom est obligatoire.',
            'prenom.required' => 'Le prénom est obligatoire.',
            'email.required' => 'L\'adresse email est obligatoire.',
            'email.email' => 'L\'adresse email n\'est pas valide.',
            'email.unique' => 'Cette adresse email est déjà utilisée.',
            'mot_de_passe.required' => 'Le mot de passe est obligatoire.',
            'mot_de_passe.confirmed' => 'La confirmation du mot de passe ne correspond pas.',
            'mot_de_passe.min' => 'Le mot de passe doit contenir au moins 8 caractères.',
            'role.in' => 'Le rôle sélectionné n\'est pas autorisé à l\'inscription.',
        ];
    }
}
