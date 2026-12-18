<?php

namespace App\Listeners;

use App\Enums\CanalNotification;
use App\Enums\NiveauAlerte;
use App\Events\AlerteGeneree;
use App\Models\Alerte;
use App\Models\HistoriqueNotification;
use App\Models\Utilisateur;
use App\Notifications\AlerteNotification;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Support\Facades\Log;

/**
 * ============================================================
 * Listener EnvoyerNotificationsAlerteListener
 * ============================================================
 *
 * Réagit à l'événement AlerteGeneree pour envoyer les
 * notifications aux destinataires appropriés.
 *
 * Implémente ShouldQueue → traitement asynchrone.
 * L'envoi ne bloque JAMAIS la réponse HTTP.
 *
 * Politique d'escalade (définie dans le rapport) :
 *
 *   AVERTISSEMENT :
 *     → Patient (push mobile)
 *     → Médecin traitant (push mobile)
 *
 *   URGENCE :
 *     → Patient (push + SMS + email)
 *     → Médecin traitant (push + SMS + email)
 *     → Proches/Famille (push + SMS)
 *
 * Traçabilité :
 *   Chaque envoi est enregistré dans HistoriqueNotification
 *   (succès ou échec) pour l'audit et la ré-escalade.
 * ============================================================
 */
class EnvoyerNotificationsAlerteListener implements ShouldQueue
{
    /**
     * Queue dédiée aux notifications d'alertes.
     * Séparée de la queue générale pour prioriser les urgences.
     */
    public string $queue = 'notifications';

    /**
     * Nombre de tentatives en cas d'échec.
     */
    public int $tries = 3;

    // ─────────────────────────────────────────────────────────────────────
    // HANDLER PRINCIPAL
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Traite l'événement AlerteGeneree.
     */
    public function handle(AlerteGeneree $event): void
    {
        $alerte = $event->alerte->load([
            'patient.medecins',   // Médecins du patient
            'patient.famille',    // Proches du patient
        ]);

        $patient = $alerte->patient;
        $niveau = $alerte->niveau;

        // ── 1. Notifier le patient (toujours) ────────────────────────────
        $this->notifierDestinataire($alerte, $patient, $niveau);

        // ── 2. Notifier les médecins traitants ────────────────────────────
        foreach ($patient->medecins as $medecin) {
            $this->notifierDestinataire($alerte, $medecin, $niveau);
        }

        // ── 3. Notifier les proches — uniquement en cas d'URGENCE ─────────
        if ($niveau === NiveauAlerte::URGENT) {
            foreach ($patient->famille as $proche) {
                $this->notifierDestinataire($alerte, $proche, $niveau);
            }
        }

        // ── 4. Marquer l'alerte comme envoyée (transition d'état) ─────────
        $alerte->marquerEnvoyee();

    }

    // ─────────────────────────────────────────────────────────────────────
    // MÉTHODES PRIVÉES
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Envoie la notification à un destinataire et trace le résultat.
     */
    private function notifierDestinataire(
        Alerte $alerte,
        Utilisateur $destinataire,
        NiveauAlerte $niveau
    ): void {

        // Détermine les canaux selon le niveau
        $canaux = CanalNotification::canauPourNiveau($niveau);

        foreach ($canaux as $canal) {
            $this->envoyerEtTracer($alerte, $destinataire, $canal);
        }
    }

    /**
     * Tente l'envoi via un canal et trace le résultat en base.
     */
    private function envoyerEtTracer(
        Alerte $alerte,
        Utilisateur $destinataire,
        CanalNotification $canal
    ): void {

        $erreur = null;
        $envoye = false;

        try {
            // Envoi via le système de notification Laravel
            $destinataire->notify(new AlerteNotification($alerte));
            $envoye = true;

        } catch (\Throwable $e) {
            // L'erreur est capturée mais ne bloque pas les autres envois
            $erreur = $e::class;

            Log::error('[EnvoyerNotificationsAlerteListener] '.__FUNCTION__);
        }

        // Traçabilité en base (succès ou échec)
        HistoriqueNotification::create([
            'alerte_id' => $alerte->id,
            'destinataire_id' => $destinataire->id,
            'canal' => $canal->value,
            'envoye' => $envoye,
            'erreur' => $erreur,
            'envoye_a' => now(),
        ]);
    }

    /**
     * Gestion des erreurs fatales du Listener lui-même.
     * Appelé par Laravel si le job échoue après tous les tries.
     */
    public function failed(AlerteGeneree $event, \Throwable $exception): void
    {
        Log::critical('[EnvoyerNotificationsAlerteListener] '.__FUNCTION__);
    }
}
