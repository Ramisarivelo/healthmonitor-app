<?php

namespace App\Http\Requests\Utilisateurs;

use Illuminate\Foundation\Http\FormRequest;

/**
 * RequeteAffectationMedecin
 *
 * Validation pour l'affectation d'un médecin à un patient.
 *
 * CORRECTIF : La logique d'autorisation était inversée.
 * - Avant : Seul ADMIN ou MEDECIN pouvait affecter
 * - Après : Tout utilisateur authentifié peut demander une affectation
 *
 * Cas d'usage :
 * - Un patient peut demander à être suivi par un médecin
 * - Un médecin peut affecter directement un patient à lui-même
 * - Un admin peut affecter n'importe quel médecin à n'importe quel patient
 */
class RequeteAffectationMedecin extends FormRequest
{
    /**
     * Détermine si l'utilisateur est autorisé à faire cette requête.
     *
     * CORRECTIF : Autoriser tout utilisateur authentifié.
     * Les permissions métier (qui peut affecter qui) sont gérées
     * par le service UtilisateurService, pas ici.
     */
    public function authorize(): bool
    {
        // Tout utilisateur authentifié peut faire une demande d'affectation
        // Les vérifications spécifiques sont faites dans le contrôleur/service
        return $this->user() !== null;
    }

    /**
     * Règles de validation.
     *
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'medecin_id' => ['required', 'uuid', 'exists:utilisateurs,id'],
            'message' => ['nullable', 'string', 'max:500'],
        ];
    }

    /**
     * Messages d'erreur personnalisés.
     *
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'medecin_id.required' => "L'identifiant du médecin est obligatoire.",
            'medecin_id.uuid' => "L'identifiant du médecin doit être un UUID valide.",
            'medecin_id.exists' => "Ce médecin n'existe pas dans le système.",
            'message.max' => 'Le message ne peut pas dépasser 500 caractères.',
        ];
    }

    /**
     * Prépare les données pour la validation.
     */
    protected function prepareForValidation(): void
    {
        // Nettoyer le message si présent
        if ($this->has('message')) {
            $this->merge([
                'message' => trim($this->input('message')),
            ]);
        }
    }
}
