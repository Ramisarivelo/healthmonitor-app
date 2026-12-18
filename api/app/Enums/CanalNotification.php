<?php

namespace App\Enums;

/**
 * ============================================================
 * Enum CanalNotification
 * ============================================================
 *
 * Définit les canaux disponibles pour l'envoi des notifications
 * d'alertes médicales dans HealthMonitor.
 *
 * L'escalade selon le niveau d'alerte :
 *   AVERTISSEMENT → Push mobile uniquement
 *   URGENCE       → Push + SMS + Email (tous les canaux)
 * ============================================================
 */
enum CanalNotification: string
{
    /** Notification push via Firebase Cloud Messaging (FCM) */
    case PUSH = 'push';

    /** SMS via Twilio ou équivalent */
    case SMS = 'sms';

    /** Email via SMTP / Mailgun */
    case EMAIL = 'email';
    case IN_APP = 'in_app';

    /**
     * Libellé français du canal.
     */
    public function libelle(): string
    {
        return match ($this) {
            self::PUSH => 'Notification mobile',
            self::SMS => 'SMS',
            self::EMAIL => 'Email',
            self::IN_APP => 'Notification interne',
        };
    }

    /**
     * Retourne les canaux à utiliser selon le niveau d'alerte.
     * Implémente la politique d'escalade définie dans le rapport.
     *
     * @return CanalNotification[]
     */
    public static function canauPourNiveau(NiveauAlerte $niveau): array
    {
        return match ($niveau) {
            NiveauAlerte::NORMAL => [],
            NiveauAlerte::AVERTISSEMENT => [self::PUSH],
            NiveauAlerte::URGENT => [self::PUSH, self::SMS, self::EMAIL],
        };
    }

    public static function valeurs(): array
    {
        return array_column(self::cases(), 'value');
    }
}
