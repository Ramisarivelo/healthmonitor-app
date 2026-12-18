<?php

namespace App\Http\Requests\Admin;

use Illuminate\Contracts\Validation\ValidationRule;
use Illuminate\Contracts\Validation\Validator;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Http\Exceptions\HttpResponseException;

class RequeteConfigurationSecurite extends FormRequest
{
    /**
     * Determine if the user is authorized to make this request.
     */
    public function authorize(): bool
    {
        // On suppose que le middleware auth et admin est déjà passé
        return true;
    }

    /**
     * Get the validation rules that apply to the request.
     *
     * @return array<string, ValidationRule|array<mixed>|string>
     */
    public function rules(): array
    {
        return [
            'id' => ['nullable', 'string', 'uuid'],
            'mdp_longueur_min' => ['required', 'integer', 'min:8', 'max:128'],
            'mdp_complexite_requise' => ['nullable', 'boolean'],
            'mdp_majuscule_requis' => ['nullable', 'boolean'],
            'mdp_chiffre_requis' => ['nullable', 'boolean'],
            'mdp_symbole_requis' => ['nullable', 'boolean'],
            'mdp_expiration_jours' => ['required', 'integer', 'min:0', 'max:365'],
            'session_duree_minutes' => ['required', 'integer', 'min:5', 'max:1440'],
            'session_max_simultanees' => ['required', 'integer', 'min:1', 'max:10'],
            'double_auth_obligatoire' => ['nullable', 'boolean'],
            'verrouillage_tentatives' => ['required', 'integer', 'min:3', 'max:20'],
            'verrouillage_duree_min' => ['required', 'integer', 'min:1', 'max:1440'],
            'ips_autorisees_admin' => ['nullable', 'array'],
            'ips_autorisees_admin.*' => ['ip'],
            'ips_bloquees' => ['nullable', 'array'],
            'ips_bloquees.*' => ['ip'],
            'rate_limit_requetes' => ['required', 'integer', 'min:10', 'max:1000'],
            'rate_limit_auth_tentatives' => ['required', 'integer', 'min:1', 'max:100'],
        ];
    }

    protected function failedValidation(Validator $validator)
    {
        throw new HttpResponseException(response()->json([
            'succes' => false,
            'message' => 'Données invalides',
            'erreurs' => $validator->errors(),
        ], 400));
    }
}
