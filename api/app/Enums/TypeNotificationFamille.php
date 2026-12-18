<?php

namespace App\Enums;

/**
 * ============================================================
 * Enum TypeNotificationFamille
 * ============================================================
 *
 * Catégorise les types de notifications reçues par un proche/famille.
 *
 * Chaque type détermine :
 *  - Le niveau de priorité de la notification push
 *  - Le canal de diffusion (push seul, ou push + SMS + email)
 *  - L'icône et la couleur affichées dans Flutter
 *  - La durée de conservation dans l'historique
 */
enum TypeNotificationFamille: string
{
    // ── Alertes vitales ───────────────────────────────────────────────────
    /** Alerte critique : paramètre vital en zone dangereuse */
    case ALERTE_CRITIQUE = 'alerte_critique';

    /** Alerte urgente : paramètre vital hors seuil urgent */
    case ALERTE_URGENTE = 'alerte_urgente';

    /** Avertissement : paramètre hors plage normale (non critique) */
    case AVERTISSEMENT = 'avertissement';

    // ── Événements du patient ─────────────────────────────────────────────
    /** Le patient n'a pas saisi de mesure depuis N heures */
    case INACTIVITE = 'inactivite';

    /** Le patient a explicitement signalé un malaise */
    case SIGNAL_DETRESSE = 'signal_detresse';

    // ── Informations système ──────────────────────────────────────────────
    /** Invitation à rejoindre le suivi d'un patient */
    case INVITATION = 'invitation';

    /** Le médecin a posté un message à destination de la famille */
    case MESSAGE_MEDECIN = 'message_medecin';

    /** Résolution d'une alerte précédente */
    case RESOLUTION = 'resolution';

    // ─────────────────────────────────────────────────────────────────────

    /** Libellé affiché dans l'interface Flutter. */
    public function libelle(): string
    {
        return match ($this) {
            self::ALERTE_CRITIQUE => '🚨 Alerte critique',
            self::ALERTE_URGENTE => '⚠️ Alerte urgente',
            self::AVERTISSEMENT => '⚡ Avertissement',
            self::INACTIVITE => '⏰ Inactivité détectée',
            self::SIGNAL_DETRESSE => '🆘 Signal de détresse',
            self::INVITATION => '📩 Invitation',
            self::MESSAGE_MEDECIN => '👨‍⚕️ Message médecin',
            self::RESOLUTION => '✅ Alerte résolue',
        };
    }

    /**
     * Niveau de priorité pour les notifications push.
     * 'high' = notification affichée immédiatement même en mode silence.
     */
    public function prioritePush(): string
    {
        return match ($this) {
            self::ALERTE_CRITIQUE,
            self::SIGNAL_DETRESSE => 'critical',  // Sonore même en mode Ne pas déranger
            self::ALERTE_URGENTE => 'high',
            self::INACTIVITE => 'normal',
            default => 'low',
        };
    }

    /**
     * Indique si cette notification doit aussi être envoyée par SMS.
     * Réservé aux situations critiques pour assurer la réception.
     */
    public function envoyerSms(): bool
    {
        return in_array($this, [
            self::ALERTE_CRITIQUE,
            self::SIGNAL_DETRESSE,
        ]);
    }

    /**
     * Couleur hex associée pour l'interface Flutter.
     */
    public function couleurHex(): string
    {
        return match ($this) {
            self::ALERTE_CRITIQUE => '#9C27B0',  // Violet — criticité extrême
            self::SIGNAL_DETRESSE => '#F44336',  // Rouge
            self::ALERTE_URGENTE => '#FF5722',  // Orange foncé
            self::AVERTISSEMENT => '#FF9800',  // Orange
            self::INACTIVITE => '#2196F3',  // Bleu
            self::MESSAGE_MEDECIN => '#009688',  // Vert sarcelle
            self::RESOLUTION => '#4CAF50',  // Vert
            default => '#757575',  // Gris
        };
    }

    /** Retourne toutes les valeurs string (pour validation). */
    public static function valeurs(): array
    {
        return array_column(self::cases(), 'value');
    }
}
