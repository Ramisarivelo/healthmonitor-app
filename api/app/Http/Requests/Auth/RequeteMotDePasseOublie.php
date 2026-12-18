<?php

namespace App\Http\Requests\Auth;

use Illuminate\Foundation\Http\FormRequest;

/**
 * CORRECTIF SÉCURITÉ : Suppression de la règle 'exists:utilisateurs,email'
 * qui révélait l'existence d'un compte (attaque par énumération d'utilisateurs).
 * Le service gère silencieusement le cas email inexistant.
 */
class RequeteMotDePasseOublie extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            // CORRECTIF : 'exists:utilisateurs,email' supprimé intentionnellement
            'email' => ['required', 'email'],
        ];
    }

    public function messages(): array
    {
        return [
            'email.required' => 'L\'adresse email est obligatoire.',
            'email.email' => 'L\'adresse email n\'est pas valide.',
        ];
    }
}
