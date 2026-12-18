<?php

namespace App\Policies;

use App\Models\Utilisateur;
use Illuminate\Support\Facades\DB;

/**
 * ============================================================
 * ParametreVitalPolicy — Autorisations pour les mesures vitales
 * ============================================================
 *
 * Contrôle l'accès aux mesures vitales selon les rôles :
 * - Patient : accès à ses propres mesures
 * - Médecin : accès aux mesures de ses patients affectés
 * - Admin : accès total
 */
class ParametreVitalPolicy
{
    /**
     * Vérifie si l'utilisateur peut lire les mesures d'un patient.
     */
    public function lire(Utilisateur $demandeur, string $patientId): bool
    {
        // Admin : tout accès
        if ($demandeur->aLaRole('admin')) {
            return true;
        }

        // Patient : ses propres mesures
        if ($demandeur->aLaRole('patient') && $demandeur->id === $patientId) {
            return true;
        }

        // Médecin : patient affecté ?
        if ($demandeur->aLaRole('medecin')) {
            return DB::table('patient_medecin')
                ->where('medecin_id', $demandeur->id)
                ->where('patient_id', $patientId)
                ->where('actif', true)
                ->exists();
        }

        return false;
    }

    /**
     * Vérifie si l'utilisateur peut écrire (créer/modifier) des mesures pour un patient.
     */
    public function ecrire(Utilisateur $demandeur, string $patientId): bool
    {
        // Admin : tout accès
        if ($demandeur->aLaRole('admin')) {
            return true;
        }

        // Patient : ses propres mesures
        if ($demandeur->aLaRole('patient') && $demandeur->id === $patientId) {
            return true;
        }

        // Médecin : patient affecté ?
        if ($demandeur->aLaRole('medecin')) {
            return DB::table('patient_medecin')
                ->where('medecin_id', $demandeur->id)
                ->where('patient_id', $patientId)
                ->where('actif', true)
                ->exists();
        }

        return false;
    }
}
