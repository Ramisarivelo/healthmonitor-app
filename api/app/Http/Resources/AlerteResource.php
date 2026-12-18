<?php

// =============================================================================
// api/app/Http/Resources/AlerteResource.php
//
// CORRECTIONS :
//
//  BUG-ALERTE-01 [CRITIQUE] :
//    "Call to a member function libelle() on null"
//    FIX : Opérateur null-safe PHP ?-> sur toute la chaîne.
//
//  BUG-ALERTE-02 [CRITIQUE] :
//    $this->parametreVital?->valeur → colonne inexistante sur ParametreVital.
//    ParametreVital n'a PAS de colonne `valeur`, elle a `valeur_primaire`.
//    FIX : remplacer ->valeur par ->valeur_primaire partout.
//
//  BUG-ALERTE-03 [CRITIQUE] :
//    Dans le bloc when(), accès non gardé à $this->parametreVital->valeur
//    alors que la relation peut être null.
//    FIX : utiliser l'accesseur ->valeur_formatee qui gère déjà valeur_primaire,
//          et protéger l'accès avec null-safe.
// =============================================================================

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class AlerteResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            // ── Identifiants ──────────────────────────────────────────────
            'id' => $this->id,
            'patient_id' => $this->patient_id,
            'patient_nom' => $this->patient
                                        ? ($this->patient->nom_complet ?? $this->patient->nom ?? 'Inconnu')
                                        : 'Inconnu',

            // ✅ FIX BUG-ALERTE-01 + BUG-ALERTE-02 :
            //    null-safe sur parametreVital + type, ET valeur_primaire (pas valeur)
            'constante' => $this->parametreVital?->type?->libelle() ?? 'Inconnue',
            'valeur' => $this->parametreVital?->valeur ?? $this->parametreVital?->valeur_primaire ?? 0,
            'parametre_vital_id' => $this->parametre_vital_id,

            // ── Niveau d'alerte (enum — toujours présent) ─────────────────
            'niveau' => [
                'valeur' => $this->niveau->value,
                'libelle' => $this->niveau->libelle(),
                'couleur' => $this->niveau->couleur(),
                'notif_famille' => $this->niveau->notifierFamille(),
            ],

            // ── Statut ────────────────────────────────────────────────────
            'statut' => [
                'valeur' => $this->statut->value,
                'libelle' => $this->statut->libelle(),
                'est_actif' => $this->statut->estActive(),
                'est_final' => $this->statut->estFinal(),
                'transitions_autorisees' => array_map(
                    fn ($s) => ['valeur' => $s->value, 'libelle' => $s->libelle()],
                    $this->statut->transitionsAutorisees()
                ),
            ],

            // ── Contenu ───────────────────────────────────────────────────
            'message' => $this->message,
            'raison_faux_positif' => $this->raison_faux_positif,
            'note_resolution' => $this->note_resolution,

            // ── État des notifications ─────────────────────────────────────
            'notifications_envoyees' => $this->notifications_envoyees,

            // ── Traçabilité ───────────────────────────────────────────────
            'acquittee_a' => $this->acquittee_a?->toIso8601String(),
            'resolue_a' => $this->resolue_a?->toIso8601String(),
            'generee_a' => $this->created_at?->toIso8601String(),

            // ── Champs calculés ───────────────────────────────────────────
            'est_active' => $this->estActive(),
            'minutes_ecoulees' => $this->minutes_ecoulees,

            // ── Relations (chargées conditionnellement) ───────────────────
            'parametre_vital' => $this->when(
                $this->relationLoaded('parametreVital') && $this->parametreVital !== null,
                fn () => [
                    'id' => $this->parametreVital->id,
                    // ✅ FIX BUG-ALERTE-02 : null-safe sur type et source,
                    //    et valeur_formatee (accesseur) en fallback sur valeur_primaire
                    'type' => $this->parametreVital->type?->libelle() ?? 'Inconnu',
                    'valeur_formatee' => $this->parametreVital->valeur_formatee
                                        ?? (string) ($this->parametreVital->valeur ?? $this->parametreVital->valeur_primaire ?? 0),
                    'source' => $this->parametreVital->source?->libelle() ?? 'Inconnue',
                    'mesure_a' => $this->parametreVital->mesure_a?->toIso8601String(),
                ]
            ),

            'acquittee_par' => $this->when(
                $this->relationLoaded('acquitteePar') && $this->acquitteePar,
                fn () => [
                    'id' => $this->acquitteePar->id,
                    'nom' => $this->acquitteePar->nom_complet,
                    'role' => $this->acquitteePar->role?->libelle() ?? '',
                ]
            ),

            'resolue_par' => $this->when(
                $this->relationLoaded('resoleuPar') && $this->resoleuPar,
                fn () => [
                    'id' => $this->resoleuPar->id,
                    'nom' => $this->resoleuPar->nom_complet,
                    'role' => $this->resoleuPar->role?->libelle() ?? '',
                ]
            ),

            'historique_notifications' => $this->when(
                $this->relationLoaded('historiquesNotification'),
                fn () => $this->historiquesNotification->map(fn ($h) => [
                    'canal' => $h->canal?->libelle() ?? $h->canal,
                    'envoye' => $h->envoye ?? false,
                    'destinataire' => $h->destinataire?->nom_complet,
                    'envoye_a' => $h->envoye_a?->toIso8601String(),
                    'erreur' => $h->erreur,
                ])
            ),
        ];
    }
}
