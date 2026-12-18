<?php

namespace App\Http\Requests\Medecin;

use App\Enums\RoleUtilisateur;
use App\Enums\TypeParametreVital;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

/**
 * ============================================================
 * RequeteAjusterSeuils
 * ============================================================
 *
 * Valide la configuration des seuils d'alerte personnalisés
 * pour un patient par son médecin.
 *
 * Structure des seuils (valeur primaire) :
 *   min_urgence_primaire < min_normal_primaire < max_normal_primaire < max_urgence_primaire
 *
 * La valeur secondaire est utilisée pour la tension artérielle (diastolique).
 * ============================================================
 */
class RequeteAjusterSeuils extends FormRequest
{
    /**
     * Seuls les médecins et admins peuvent ajuster les seuils.
     */
    public function authorize(): bool
    {
        $role = $this->user()?->role;

        return $role === RoleUtilisateur::MEDECIN
            || $role === RoleUtilisateur::ADMIN;
    }

    /**
     * Règles de validation pour la configuration des seuils.
     */
    public function rules(): array
    {
        return [
            // Type de paramètre vital (obligatoire)
            'type' => [
                'required',
                'string',
                Rule::in(array_column(TypeParametreVital::cases(), 'value')),
            ],

            // Seuils valeur primaire (obligatoires)
            'min_urgence_primaire' => ['required', 'numeric', 'min:0', 'max:9999'],
            'min_normal_primaire' => ['required', 'numeric', 'min:0', 'max:9999', 'gt:min_urgence_primaire'],
            'max_normal_primaire' => ['required', 'numeric', 'min:0', 'max:9999', 'gt:min_normal_primaire'],
            'max_urgence_primaire' => ['required', 'numeric', 'min:0', 'max:9999', 'gt:max_normal_primaire'],

            // Seuils valeur secondaire (optionnels — tension artérielle diastolique)
            'min_urgence_secondaire' => ['nullable', 'numeric', 'min:0', 'max:9999'],
            'min_normal_secondaire' => ['nullable', 'numeric', 'min:0', 'max:9999'],
            'max_normal_secondaire' => ['nullable', 'numeric', 'min:0', 'max:9999'],
            'max_urgence_secondaire' => ['nullable', 'numeric', 'min:0', 'max:9999'],

            // Note clinique optionnelle du médecin
            'notes_medecin' => ['nullable', 'string', 'max:500'],
        ];
    }

    /**
     * Messages d'erreur personnalisés.
     */
    public function messages(): array
    {
        return [
            'type.required' => 'Le type de paramètre vital est obligatoire.',
            'type.in' => 'Type de paramètre invalide.',
            'min_urgence_primaire.required' => 'Le seuil minimum d\'urgence est obligatoire.',
            'min_normal_primaire.required' => 'Le seuil minimum normal est obligatoire.',
            'max_normal_primaire.required' => 'Le seuil maximum normal est obligatoire.',
            'max_urgence_primaire.required' => 'Le seuil maximum d\'urgence est obligatoire.',
            'min_normal_primaire.gt' => 'Le seuil minimum normal doit être supérieur au seuil minimum d\'urgence.',
            'max_normal_primaire.gt' => 'Le seuil maximum normal doit être supérieur au seuil minimum normal.',
            'max_urgence_primaire.gt' => 'Le seuil maximum d\'urgence doit être supérieur au seuil maximum normal.',
        ];
    }

    /**
     * Attributs lisibles.
     */
    public function attributes(): array
    {
        return [
            'type' => 'type de paramètre',
            'min_urgence_primaire' => 'seuil minimum d\'urgence',
            'min_normal_primaire' => 'seuil minimum normal',
            'max_normal_primaire' => 'seuil maximum normal',
            'max_urgence_primaire' => 'seuil maximum d\'urgence',
            'notes_medecin' => 'notes médicales',
        ];
    }
}
