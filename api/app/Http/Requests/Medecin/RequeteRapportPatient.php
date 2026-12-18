<?php

namespace App\Http\Requests\Medecin;

use App\Enums\RoleUtilisateur;
use Illuminate\Foundation\Http\FormRequest;

/**
 * ============================================================
 * RequeteRapportPatient
 * ============================================================
 *
 * Valide les paramètres de génération d'un rapport mensuel patient.
 * Body attendu : { "mois": 1-12, "annee": 2020-2030 }
 * ============================================================
 */
class RequeteRapportPatient extends FormRequest
{
    /**
     * Seuls médecins et admins peuvent générer des rapports.
     */
    public function authorize(): bool
    {
        $role = $this->user()?->role;

        return $role === RoleUtilisateur::MEDECIN
            || $role === RoleUtilisateur::ADMIN;
    }

    /**
     * Règles de validation.
     */
    public function rules(): array
    {
        return [
            'mois' => ['required', 'integer', 'min:1', 'max:12'],
            'annee' => ['required', 'integer', 'min:2020', 'max:'.(date('Y') + 1)],
        ];
    }

    /**
     * Messages d'erreur personnalisés.
     */
    public function messages(): array
    {
        return [
            'mois.required' => 'Le mois est obligatoire.',
            'mois.min' => 'Le mois doit être compris entre 1 et 12.',
            'mois.max' => 'Le mois doit être compris entre 1 et 12.',
            'annee.required' => 'L\'année est obligatoire.',
            'annee.min' => 'L\'année minimale est 2020.',
            'annee.max' => 'L\'année ne peut pas être dans le futur.',
        ];
    }
}
