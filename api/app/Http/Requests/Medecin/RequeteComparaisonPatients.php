<?php

namespace App\Http\Requests\Medecin;

use App\Enums\RoleUtilisateur;
use App\Enums\TypeParametreVital;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

/**
 * ============================================================
 * RequeteComparaisonPatients
 * ============================================================
 *
 * Valide la sélection de patients et du paramètre pour
 * la fonctionnalité de comparaison de tendances.
 * ============================================================
 */
class RequeteComparaisonPatients extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user()?->aLaRole(RoleUtilisateur::MEDECIN)
            || $this->user()?->aLaRole(RoleUtilisateur::ADMIN);
    }

    public function rules(): array
    {
        return [
            // Liste d'UUIDs de patients (2 à 5 patients max)
            'patient_ids' => ['required', 'array', 'min:2', 'max:5'],
            'patient_ids.*' => ['required', 'uuid', 'exists:utilisateurs,id'],

            // Type de paramètre vital à comparer
            'type' => ['required', 'string', Rule::in(TypeParametreVital::valeurs())],
        ];
    }

    public function messages(): array
    {
        return [
            'patient_ids.required' => 'Veuillez sélectionner au moins 2 patients.',
            'patient_ids.min' => 'La comparaison nécessite au moins 2 patients.',
            'patient_ids.max' => 'La comparaison est limitée à 5 patients maximum.',
            'patient_ids.*.uuid' => 'Identifiant de patient invalide.',
            'patient_ids.*.exists' => 'Un patient sélectionné n\'existe pas.',
            'type.required' => 'Le type de paramètre est obligatoire.',
            'type.in' => 'Type de paramètre invalide.',
        ];
    }
}
