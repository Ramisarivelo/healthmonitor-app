<?php

namespace App\Http\Requests\ProfilMedical;

use App\Enums\GroupeSanguin;
use App\Enums\SexeBiologique;
use Illuminate\Foundation\Http\FormRequest;

/**
 * RequeteCreerProfilMedical — Validation de la création d'un profil médical.
 *
 * Aucun champ n'est strictement obligatoire pour la création initiale :
 * le profil peut être créé vide puis enrichi progressivement.
 * Cependant, certains champs sont requis pour activer le monitoring complet.
 */
class RequeteCreerProfilMedical extends FormRequest
{
    public function authorize(): bool
    {
        // Patient crée son propre profil, admin crée pour n'importe qui
        $idCible = $this->route('utilisateurId') ?? $this->user()?->id;

        return $this->user()?->id === $idCible
            || $this->user()?->aLaRole('admin')
            || $this->user()?->aLaRole('medecin');
    }

    public function rules(): array
    {
        return [
            // ── Données anthropométriques ──────────────────────────────────
            'groupe_sanguin' => ['nullable', 'string', 'in:'.implode(',', GroupeSanguin::valeurs())],
            'sexe' => ['nullable', 'string', 'in:'.implode(',', SexeBiologique::valeurs())],
            'age' => ['nullable', 'integer', 'min:0', 'max:150'],
            'date_naissance' => ['nullable', 'date', 'before:today', 'after:1900-01-01'],
            'poids_kg' => ['nullable', 'numeric', 'min:0.5', 'max:500'],
            'taille_cm' => ['nullable', 'numeric', 'min:30', 'max:300'],

            // ── Informations médicales générales ───────────────────────────
            'notes_medicales' => ['nullable', 'string', 'max:5000'],
            'medecin_traitant_id' => ['nullable', 'uuid', 'exists:utilisateurs,id'],
            'medecin_traitant_nom' => ['nullable', 'string', 'max:200'],
            'assurance_maladie_num' => ['nullable', 'string', 'max:50'],

            // ── Informations complémentaires ───────────────────────────────
            'profession' => ['nullable', 'string', 'max:100'],
            'situation_familiale' => ['nullable', 'string', 'in:celibataire,marie,pacse,divorce,veuf,autre'],
            'lieu_naissance' => ['nullable', 'string', 'max:200'],

            // ── Contact d'urgence ──────────────────────────────────────────
            'contact_urgence_nom' => ['nullable', 'string', 'max:200'],
            'contact_urgence_tel' => ['nullable', 'string', 'max:20'],
            'contact_urgence_lien' => ['nullable', 'string', 'in:parent,enfant,conjoint,fratrie,ami,autre'],
        ];
    }

    public function messages(): array
    {
        return [
            'groupe_sanguin.in' => 'Groupe sanguin invalide. Valeurs acceptées : '.implode(', ', GroupeSanguin::valeurs()),
            'sexe.in' => 'Sexe invalide. Valeurs acceptées : '.implode(', ', SexeBiologique::valeurs()),
            'age.min' => 'L\'âge ne peut pas être négatif.',
            'age.max' => 'L\'âge ne peut pas dépasser 150 ans.',
            'date_naissance.before' => 'La date de naissance doit être dans le passé.',
            'poids_kg.min' => 'Le poids doit être supérieur à 0.5 kg.',
            'poids_kg.max' => 'Le poids ne peut pas dépasser 500 kg.',
            'taille_cm.min' => 'La taille doit être supérieure à 30 cm.',
            'taille_cm.max' => 'La taille ne peut pas dépasser 300 cm.',
            'medecin_traitant_id.exists' => 'Ce médecin n\'existe pas dans le système.',
        ];
    }
}
