<?php

namespace App\Http\Requests\Alertes;

use Illuminate\Foundation\Http\FormRequest;

/**
 * RequeteAcquittersAlerte
 * L'accusé de réception ne requiert aucun champ supplémentaire.
 * L'identité de l'acquitteur est extraite du token Sanctum.
 */
class RequeteAcquitterAlerte extends FormRequest
{
    public function authorize(): bool
    {
        return auth()->check();
    }

    public function rules(): array
    {
        return [];  // Pas de données requises dans le body
    }
}
