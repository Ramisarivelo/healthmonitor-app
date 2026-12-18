<?php

namespace App\Http\Requests\Medecin;

use App\Enums\RoleUtilisateur;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

/**
 * ============================================================
 * RequeteRecherchePatient
 * ============================================================
 *
 * Valide les paramètres de recherche et filtrage des patients
 * dans le tableau de bord médecin.
 *
 * Principe Clean Architecture :
 *   La validation est dans la couche Présentation (HTTP).
 *   Le service reçoit des données déjà propres et validées.
 * ============================================================
 */
class RequeteRecherchePatient extends FormRequest
{
    /**
     * Seuls les médecins et admins accèdent au dashboard médecin.
     */
    public function authorize(): bool
    {
        $role = $this->user()?->role;

        return $role === RoleUtilisateur::MEDECIN
            || $role === RoleUtilisateur::ADMIN;
    }

    /**
     * Règles de validation pour les paramètres de recherche.
     * Tous les champs sont optionnels (recherche progressive).
     */
    public function rules(): array
    {
        return [
            // Terme de recherche libre (nom, prénom, email)
            'recherche' => ['nullable', 'string', 'min:2', 'max:100'],

            // Filtre par statut d'alerte du patient
            'statut_alerte' => [
                'nullable',
                'string',
                Rule::in(['avec_urgence', 'avec_avertissement', 'stable']),
            ],

            // Filtre par statut du compte
            'statut_compte' => [
                'nullable',
                'string',
                Rule::in(['actif', 'suspendu', 'inactif']),
            ],

            // Pagination
            'par_page' => ['nullable', 'integer', 'min:5', 'max:50'],
        ];
    }

    public function messages(): array
    {
        return [
            'recherche.min' => 'La recherche doit contenir au moins 2 caractères.',
            'statut_alerte.in' => 'Filtre d\'alerte invalide. Valeurs : avec_urgence, avec_avertissement, stable.',
            'statut_compte.in' => 'Statut de compte invalide.',
        ];
    }
}
