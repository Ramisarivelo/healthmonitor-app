<?php

namespace App\Notifications;

use Illuminate\Notifications\Messages\MailMessage;
use Illuminate\Notifications\Notification;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Config;
use Illuminate\Support\Facades\URL;

/**
 * Lien signé envoyé à l'inscription via le transport configuré dans Laravel.
 */
class EmailVerificationNotification extends Notification
{
    // Pas de "use Queueable" — envoi synchrone total

    /**
     * Canal de livraison : uniquement email.
     */
    public function via(object $notifiable): array
    {
        return ['mail'];
    }

    /**
     * Construit le message email de vérification avec design médical vert.
     */
    public function toMail(object $notifiable): MailMessage
    {
        $verificationUrl = $this->verificationUrl($notifiable);

        return (new MailMessage)
            ->subject('✅ HealthMonitor — Vérifiez votre adresse email')
            ->view('emails.verification', [
                'notifiable' => $notifiable,
                'verificationUrl' => $verificationUrl,
            ]);
    }

    /**
     * Génère l'URL signée temporaire de vérification (60 min).
     */
    protected function verificationUrl(object $notifiable): string
    {
        return URL::temporarySignedRoute(
            'auth.verifier-email',
            Carbon::now()->addMinutes(Config::get('auth.verification.expire', 60)),
            [
                'id' => $notifiable->getKey(),
                'hash' => sha1($notifiable->getEmailForVerification()),
            ]
        );
    }
}
