<?php

namespace App\Notifications;

use Illuminate\Notifications\Messages\MailMessage;
use Illuminate\Notifications\Notification;

/**
 * ReinitalisationMotDePasseNotification — Reset MDP avec design médical vert.
 *
 * Envoi SYNCHRONE (pas de ShouldQueue, pas de Queueable).
 * Compatible Gmail SMTP (MAIL_PORT=587, MAIL_ENCRYPTION=tls).
 */
class ReinitalisationMotDePasseNotification extends Notification
{
    // Pas de "use Queueable" — envoi synchrone total

    /**
     * @param  string  $token  Token de réinitialisation en clair (haché en BDD)
     */
    public function __construct(
        private readonly string $token
    ) {}

    /**
     * Canal de livraison : uniquement email.
     */
    public function via(object $notifiable): array
    {
        return ['mail'];
    }

    /**
     * Construit le message email de réinitialisation de mot de passe.
     */
    public function toMail(object $notifiable): MailMessage
    {
        $resetUrl = config('app.frontend_url', config('app.url'))
            .'/reinitialiser-mot-de-passe?token='
            .$this->token
            .'&email='
            .urlencode($notifiable->email);

        return (new MailMessage)
            ->subject('🔐 HealthMonitor — Réinitialisez votre mot de passe')
            ->view('emails.reset-password', [
                'notifiable' => $notifiable,
                'resetUrl' => $resetUrl,
                'token' => $this->token,
            ]);
    }
}
