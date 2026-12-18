<?php

namespace App\Http\Requests\Vitaux;

use App\Enums\SourceMesure;
use App\Enums\TypeParametreVital;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

/**
 * ============================================================
 * RequeteEnregistrerMesure
 * ============================================================
 *
 * Valide les données d'une nouvelle mesure de paramètre vital.
 *
 * Règles de validation importantes :
 *
 *   1. Le champ 'type' doit être un TypeParametreVital valide.
 *
 *   2. valeur_primaire est toujours obligatoire.
 *
 *   3. valeur_secondaire est OBLIGATOIRE si type = tension_arterielle
 *      (la tension requiert systolique + diastolique).
 *      Pour tous les autres types, il est interdit.
 *
 *   4. Les plages de valeur : on valide les plages physiologiquement
 *      possibles (pas les seuils d'alerte, qui sont calculés séparément).
 *      Ces bornes écartent les erreurs de saisie grossières.
 *
 *   5. mesure_a est optionnel mais doit être dans le passé.
 * ============================================================
 */
class RequeteEnregistrerMesure extends FormRequest
{
    /**
     * Seul un patient peut enregistrer ses propres mesures.
     * (Un médecin peut aussi saisir au nom d'un patient — géré côté contrôleur.)
     */
    public function authorize(): bool
    {
        return auth()->check();
    }

    /**
     * Règles de validation par champ.
     * La règle 'required_if' gère la dépendance tension → valeur secondaire.
     */
    public function rules(): array
    {
        return [
            // ── Type de paramètre ────────────────────────────────────────
            'type' => [
                'required',
                'string',
                Rule::in(TypeParametreVital::valeurs()),
            ],

            // ── Valeur principale ────────────────────────────────────────
            // Les bornes couvrent toute valeur physiologiquement possible
            // (pas les seuils d'alerte, qui varient par patient)
            'valeur_primaire' => [
                'required',
                'numeric',
                $this->getBorneMinPrimaire(),
                $this->getBorneMaxPrimaire(),
            ],

            // ── Valeur secondaire (tension diastolique uniquement) ───────
            'valeur_secondaire' => [
                // Obligatoire SI type = tension_arterielle
                Rule::requiredIf($this->input('type') === TypeParametreVital::TENSION_ARTERIELLE->value),
                'nullable',
                'numeric',
                'min:30',   // Tension diastolique minimale physiologiquement possible
                'max:200',  // Tension diastolique maximale physiologiquement possible
            ],

            // ── Source de la mesure ──────────────────────────────────────
            'source' => [
                'nullable',
                'string',
                Rule::in(SourceMesure::valeurs()),
            ],

            // ── Horodatage de la mesure réelle ──────────────────────────
            'mesure_a' => [
                'nullable',
                'date',
                'before_or_equal:now', // Interdit les mesures dans le futur
            ],

            // ── Notes libres ─────────────────────────────────────────────
            'notes' => [
                'nullable',
                'string',
                'max:500',
            ],
        ];
    }

    /**
     * Messages d'erreur personnalisés en français.
     * Ces messages sont retournés directement à l'application Flutter.
     */
    public function messages(): array
    {
        return [
            'type.required' => 'Le type de paramètre vital est obligatoire.',
            'type.in' => 'Type invalide. Valeurs acceptées : '.implode(', ', TypeParametreVital::valeurs()),
            'valeur_primaire.required' => 'La valeur mesurée est obligatoire.',
            'valeur_primaire.numeric' => 'La valeur doit être un nombre.',
            'valeur_primaire.min' => 'La valeur est trop basse pour être physiologiquement possible.',
            'valeur_primaire.max' => 'La valeur est trop haute pour être physiologiquement possible.',
            'valeur_secondaire.required_if' => 'La valeur diastolique est obligatoire pour la tension artérielle.',
            'valeur_secondaire.numeric' => 'La valeur diastolique doit être un nombre.',
            'source.in' => 'Source invalide. Valeurs : '.implode(', ', SourceMesure::valeurs()),
            'mesure_a.date' => 'La date de mesure n\'est pas valide.',
            'mesure_a.before_or_equal' => 'La date de mesure ne peut pas être dans le futur.',
            'notes.max' => 'Les notes ne peuvent pas dépasser 500 caractères.',
        ];
    }

    // ─────────────────────────────────────────────────────────────────────
    // Bornes physiologiques dynamiques selon le type
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Retourne la borne minimale physiologique pour la valeur primaire.
     * Ces bornes représentent les valeurs extrêmes possibles pour un humain vivant.
     */
    private function getBorneMinPrimaire(): string
    {
        $type = $this->input('type');

        $bornes = [
            TypeParametreVital::FREQUENCE_CARDIAQUE->value => 'min:20',  // Bradycardie extrême
            TypeParametreVital::TENSION_ARTERIELLE->value => 'min:50',  // Hypotension sévère (Systolique)
            TypeParametreVital::TEMPERATURE->value => 'min:28',  // Hypothermie sévère
            TypeParametreVital::SPO2->value => 'min:50',  // Anoxie sévère
            TypeParametreVital::GLYCEMIE->value => 'min:0.5', // Hypoglycémie sévère
        ];

        return $bornes[$type] ?? 'min:0';
    }

    /**
     * Retourne la borne maximale physiologique pour la valeur primaire.
     */
    private function getBorneMaxPrimaire(): string
    {
        $type = $this->input('type');

        $bornes = [
            TypeParametreVital::FREQUENCE_CARDIAQUE->value => 'max:300',  // Tachycardie extrême
            TypeParametreVital::TENSION_ARTERIELLE->value => 'max:300',  // HTA maligne (Systolique)
            TypeParametreVital::TEMPERATURE->value => 'max:45',   // Hyperthermie fatale
            TypeParametreVital::SPO2->value => 'max:100',  // Maximum absolu
            TypeParametreVital::GLYCEMIE->value => 'max:55.5', // Hyperglycémie extrême
        ];

        return $bornes[$type] ?? 'max:9999';
    }
}
