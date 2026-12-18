<?php

namespace App\Http\Requests\Vitaux;

use App\Enums\RoleUtilisateur;
use App\Enums\TypeParametreVital;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Validator;

/**
 * ============================================================
 * RequeteConfigurerSeuils
 * ============================================================
 *
 * Valide la configuration des seuils d'alerte personnalisés.
 * Seul un médecin ou un admin peut configurer les seuils.
 *
 * Règle métier (cohérence des seuils) :
 *   min_urgence < min_normal < max_normal < max_urgence
 *
 * Cette contrainte est validée dans la méthode withValidator().
 * ============================================================
 */
class RequeteConfigurerSeuils extends FormRequest
{
    public function authorize(): bool
    {
        $role = $this->user()?->role;

        return $role === RoleUtilisateur::MEDECIN || $role === RoleUtilisateur::ADMIN;
    }

    public function rules(): array
    {
        return [
            'type' => ['required', 'string', Rule::in(TypeParametreVital::valeurs())],

            // ── Seuils de la valeur primaire (obligatoires) ──────────────
            'min_urgence_primaire' => ['required', 'numeric', 'min:0'],
            'min_normal_primaire' => ['required', 'numeric', 'min:0'],
            'max_normal_primaire' => ['required', 'numeric', 'min:0'],
            'max_urgence_primaire' => ['required', 'numeric', 'min:0'],

            // ── Seuils de la valeur secondaire (tension uniquement) ──────
            'min_urgence_secondaire' => ['nullable', 'numeric', 'min:0'],
            'min_normal_secondaire' => ['nullable', 'numeric', 'min:0'],
            'max_normal_secondaire' => ['nullable', 'numeric', 'min:0'],
            'max_urgence_secondaire' => ['nullable', 'numeric', 'min:0'],

            // ── Notes du médecin ─────────────────────────────────────────
            'notes_medecin' => ['nullable', 'string', 'max:500'],
        ];
    }

    /**
     * Validation supplémentaire : cohérence de l'ordre des seuils.
     * min_urgence < min_normal < max_normal < max_urgence
     */
    public function withValidator(Validator $validator): void
    {
        $validator->after(function ($v) {
            $minU = $this->input('min_urgence_primaire');
            $minN = $this->input('min_normal_primaire');
            $maxN = $this->input('max_normal_primaire');
            $maxU = $this->input('max_urgence_primaire');

            if ($minU !== null && $minN !== null && (float) $minU >= (float) $minN) {
                $v->errors()->add('min_urgence_primaire',
                    'Le seuil d\'urgence bas doit être inférieur au seuil normal bas.');
            }

            if ($minN !== null && $maxN !== null && (float) $minN >= (float) $maxN) {
                $v->errors()->add('min_normal_primaire',
                    'Le seuil normal bas doit être inférieur au seuil normal haut.');
            }

            if ($maxN !== null && $maxU !== null && (float) $maxN >= (float) $maxU) {
                $v->errors()->add('max_normal_primaire',
                    'Le seuil normal haut doit être inférieur au seuil d\'urgence haut.');
            }

            // Validation identique pour les seuils secondaires si fournis
            if ($this->filled('min_urgence_secondaire')) {
                $minU2 = $this->input('min_urgence_secondaire');
                $minN2 = $this->input('min_normal_secondaire');
                $maxN2 = $this->input('max_normal_secondaire');
                $maxU2 = $this->input('max_urgence_secondaire');

                if ((float) $minU2 >= (float) $minN2) {
                    $v->errors()->add('min_urgence_secondaire',
                        'Le seuil urgence bas (secondaire) doit être < seuil normal bas.');
                }
                if ((float) $minN2 >= (float) $maxN2) {
                    $v->errors()->add('min_normal_secondaire',
                        'Le seuil normal bas (secondaire) doit être < seuil normal haut.');
                }
                if ((float) $maxN2 >= (float) $maxU2) {
                    $v->errors()->add('max_normal_secondaire',
                        'Le seuil normal haut (secondaire) doit être < seuil urgence haut.');
                }
            }
        });
    }

    public function messages(): array
    {
        return [
            'type.required' => 'Le type de paramètre est obligatoire.',
            'type.in' => 'Type de paramètre invalide.',
            'min_urgence_primaire.required' => 'Le seuil d\'urgence bas est obligatoire.',
            'min_normal_primaire.required' => 'Le seuil normal bas est obligatoire.',
            'max_normal_primaire.required' => 'Le seuil normal haut est obligatoire.',
            'max_urgence_primaire.required' => 'Le seuil d\'urgence haut est obligatoire.',
        ];
    }
}
