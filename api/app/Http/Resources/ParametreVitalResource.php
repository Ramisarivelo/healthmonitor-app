<?php

namespace App\Http\Resources;

use App\Models\MesureVitale;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * ============================================================
 * ParametreVitalResource — Transformateur JSON API
 * ============================================================
 *
 * Définit la structure exacte de la réponse JSON retournée
 * à l'application Flutter pour une mesure de paramètre vital.
 *
 * Avantages des API Resources vs retour direct du modèle :
 *   - Contrôle total sur les champs exposés (sécurité)
 *   - Format stable : les changements internes du modèle
 *     ne cassent pas l'API Flutter
 *   - Enrichissement : champs calculés (valeur_formatee, icone…)
 *   - Lazy loading des relations (alerte chargée seulement si présente)
 *
 * @mixin MesureVitale
 * ============================================================
 */
class ParametreVitalResource extends JsonResource
{
    /**
     * Transforme la ressource en tableau JSON.
     * Ce tableau est sérialisé en JSON par Laravel automatiquement.
     */
    public function toArray(Request $request): array
    {
        return [
            // ── Identifiants ─────────────────────────────────────────────
            'id' => $this->id,
            'patient_id' => $this->patient_id,

            // ── Type de paramètre (avec métadonnées de l'enum) ───────────
            'type' => [
                'valeur' => $this->type_parametre?->value,
                'libelle' => $this->type_parametre?->libelle(),
                'unite' => $this->type_parametre?->unite(),
            ],

            // ── Valeurs mesurées ─────────────────────────────────────────
            'valeur_primaire' => $this->valeur,
            'valeur_secondaire' => $this->metadata['valeur_secondaire'] ?? null,
            'valeur' => $this->valeur,
            'unite' => $this->unite,
            'valeur_formatee' => $this->valeur_formatee,    // Accesseur du modèle

            // ── Niveau d'alerte (avec métadonnées de l'enum) ─────────────
            'niveau_alerte' => [
                'valeur' => $this->niveau_alerte?->value,
                'libelle' => $this->niveau_alerte?->libelle(),
                'couleur' => $this->niveau_alerte?->couleur(),  // #4CAF50 | #FF9800 | #F44336
                'est_alerte' => $this->niveau_alerte?->declencheNotification() ?? false,
            ],

            // ── Source et contexte ────────────────────────────────────────
            'source' => [
                'valeur' => $this->source?->value,
                'libelle' => $this->source?->libelle(),
            ],
            'notes' => $this->notes,
            'mesure_a' => $this->mesure_a?->toIso8601String(),

            // ── Relation : alerte associée (chargée conditionnellement) ──
            // whenLoaded() évite une requête supplémentaire si non chargée
            'alerte' => $this->when(
                $this->relationLoaded('alerte') && $this->alerte !== null,
                fn () => [
                    'id' => $this->alerte->id,
                    'niveau' => $this->alerte->niveau?->value,
                    'message' => $this->alerte->message,
                    'acquittee' => $this->alerte->acquittee_a !== null,
                    'resolue' => $this->alerte->resolue_a !== null,
                    'acquittee_a' => $this->alerte->acquittee_a?->toIso8601String(),
                ]
            ),

            // ── Horodatage de l'enregistrement en base ───────────────────
            'enregistre_a' => $this->created_at?->toIso8601String(),
        ];
    }
}
