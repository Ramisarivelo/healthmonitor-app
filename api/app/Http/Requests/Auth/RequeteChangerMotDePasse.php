<?php

namespace App\Http\Requests\Auth;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rules\Password;

class RequeteChangerMotDePasse extends FormRequest
{
    public function authorize(): bool
    {
        return auth()->check();
    }

    public function rules(): array
    {
        return [
            'ancien_mot_de_passe' => ['required', 'string'],
            'nouveau_mot_de_passe' => [
                'required',
                'confirmed',
                Password::min(8)->letters()->mixedCase()->numbers()->symbols(),
                'different:ancien_mot_de_passe',
            ],
        ];
    }

    public function messages(): array
    {
        return [
            'ancien_mot_de_passe.required' => 'L\'ancien mot de passe est obligatoire.',
            'nouveau_mot_de_passe.required' => 'Le nouveau mot de passe est obligatoire.',
            'nouveau_mot_de_passe.different' => 'Le nouveau mot de passe doit être différent de l\'ancien.',
            'nouveau_mot_de_passe.confirmed' => 'La confirmation ne correspond pas.',
        ];
    }
}
