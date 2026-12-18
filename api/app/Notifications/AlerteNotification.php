<?php

namespace App\Notifications;

use App\Enums\NiveauAlerte;
use App\Models\Alerte;
use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Notifications\Messages\MailMessage;
use Illuminate\Notifications\Messages\VonageMessage;
use Illuminate\Notifications\Notification;

/**
 * ============================================================
 * Notification AlerteNotification
 * ============================================================
 *
 * Notification Laravel multi-canal envoyée aux destinataires
 * d'une alerte médicale.
 *
 * Canaux supportés :
 *   - mail  : email formaté avec niveau et valeur mesurée
 *   - database : stockage en base pour l'historique Flutter
 *   (Le canal SMS passe par un canal custom — voir SmsChannel)
 *
 * Implémente ShouldQueue :
 *   La notification est mise en file d'attente (Redis/Queue Laravel)
 *   pour ne pas bloquer la réponse HTTP au moment de la saisie.
 *   Traitement asynchrone garantissant faible latence côté patient.
 *
 * Principe SRP :
 *   Cette classe FORMATE les notifications.
 *   NotificationService décide QUI notifier et QUAND.
 * ============================================================
 */
class AlerteNotification extends Notification implements ShouldQueue
{
    use Queueable;

    /**
     * La file de traitement prioritaire pour les urgences.
     * Les urgences passent dans la queue 'urgences' traitée en priorité.
     */
    public string $queue = 'notifications';

    /**
     * Nombre de tentatives en cas d'échec d'envoi.
     */
    public int $tries = 3;

    /**
     * Délai entre les tentatives (en secondes) : 30s, 60s, 120s.
     */
    public array $backoff = [30, 60, 120];

    /**
     * @param  Alerte  $alerte  L'alerte à notifier
     */
    public function __construct(
        private readonly Alerte $alerte
    ) {
        // Les urgences passent dans une queue prioritaire dédiée
        if ($this->alerte->niveau === NiveauAlerte::URGENT) {
            $this->queue = 'urgences';
        }
    }

    /**
     * Détermine les canaux à utiliser pour cette notification.
     * La décision dépend du niveau d'alerte (escalade).
     *
     * @param  mixed  $notifiable  Le destinataire (instance Utilisateur)
     */
    public function via(mixed $notifiable): array
    {
        $canaux = ['database']; // Toujours stocké en base (historique Flutter)

        if ($this->alerte->niveau === NiveauAlerte::AVERTISSEMENT) {
            // Avertissement → push mobile uniquement
            $canaux[] = 'mail'; // En attendant le canal FCM custom
        }

        if ($this->alerte->niveau === NiveauAlerte::URGENT) {
            // Urgence → tous les canaux disponibles
            $canaux[] = 'mail';
            // $canaux[] = 'vonage'; // SMS Vonage/Twilio (à activer selon config)
        }

        return $canaux;
    }

    // ─────────────────────────────────────────────────────────────────────
    // FORMAT EMAIL
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Formate l'email de notification d'alerte médicale.
     */
    public function toMail(mixed $notifiable): MailMessage
    {
        $niveau = $this->alerte->niveau;
        $parametreVital = $this->alerte->parametreVital;
        $patient = $this->alerte->patient;

        // Sujet de l'email adapté selon le niveau
        $sujet = match ($niveau) {
            NiveauAlerte::URGENT => "🚨 URGENCE MÉDICALE — {$patient->nom_complet}",
            NiveauAlerte::AVERTISSEMENT => "⚠️ Avertissement médical — {$patient->nom_complet}",
            default => "Information médicale — {$patient->nom_complet}",
        };

        $mail = (new MailMessage)
            ->subject($sujet)
            ->greeting("Bonjour {$notifiable->prenom},")
            ->line($this->alerte->message);

        // Détails de la mesure déclenchante
        if ($parametreVital) {
            $mail->line("**Paramètre mesuré :** {$parametreVital->type->libelle()}")
                ->line("**Valeur :** {$parametreVital->valeur_formatee}")
                ->line("**Date/heure :** {$parametreVital->mesure_a?->format('d/m/Y à H:i')}");
        }

        // Actions selon le niveau
        if ($niveau === NiveauAlerte::URGENT) {
            $mail->line('**Action requise immédiatement.**')
                ->action('Ouvrir HealthMonitor', url('/'))
                ->line('Si la situation est grave, appelez le 15 (SAMU).');
        } else {
            $mail->action('Voir dans HealthMonitor', url('/'))
                ->line('Surveillez l\'évolution et contactez votre médecin si nécessaire.');
        }

        return $mail->salutation('L\'équipe HealthMonitor');
    }

    // ─────────────────────────────────────────────────────────────────────
    // FORMAT BASE DE DONNÉES (channel database)
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Données stockées en base pour l'affichage dans Flutter.
     * La table notifications (native Laravel) stocke ces données.
     */
    public function toDatabase(mixed $notifiable): array
    {
        return [
            // Identifiants pour la navigation Flutter
            'alerte_id' => $this->alerte->id,
            'parametre_vital_id' => $this->alerte->parametre_vital_id,
            'patient_id' => $this->alerte->patient_id,

            // Données d'affichage
            'niveau' => $this->alerte->niveau->value,
            'niveau_libelle' => $this->alerte->niveau->libelle(),
            'couleur' => $this->alerte->niveau->couleur(),
            'message' => $this->alerte->message,

            // Type pour le routage côté Flutter
            'type' => 'alerte_medicale',
        ];
    }

    // ─────────────────────────────────────────────────────────────────────
    // FORMAT SMS (canal Vonage/Twilio)
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Formate le SMS (court, lisible, urgent).
     * Activé uniquement pour les URGENCES.
     *
     * @param  mixed  $notifiable
     * @return VonageMessage
     */
    // public function toVonage(mixed $notifiable): VonageMessage
    // {
    //     $patient = $this->alerte->patient;
    //     return (new VonageMessage)
    //         ->content("🚨 URGENCE HealthMonitor — {$patient->nom_complet} : {$this->alerte->message}. Ouvrez l'application.");
    // }
}
