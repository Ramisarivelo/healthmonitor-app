<?php

namespace App\Enums;

/**
 * ============================================================
 * Enum StatutLienFamille
 * ============================================================
 *
 * Représente le statut d'un lien entre un patient et un proche/famille.
 *
 * Cycle de vie d'un lien famille :
 *
 *   INVITATION_ENVOYEE
 *         ↓
 *   ACTIF  ←───── (accepté par le proche)
 *         ↓
 *   SUSPENDU  ←── (désactivé temporairement)
 *         ↓
 *   RESILIE  ←─── (suppression définitive du lien)
 *
 * Principe POO : encapsulation des états dans un Enum typé
 * pour éviter les magic strings et garantir la cohérence.
 */
enum StatutLienFamille: string
{
    /** Invitation envoyée, en attente d'acceptation par le proche */
    case INVITATION_ENVOYEE = 'invitation_envoyee';

    /** Lien actif : le proche reçoit les notifications */
    case ACTIF = 'actif';

    /** Lien suspendu temporairement (plus de notifications) */
    case SUSPENDU = 'suspendu';

    /** Lien résilié définitivement */
    case RESILIE = 'resilie';

    // ─────────────────────────────────────────────────────────────────────

    /** Libellé francophone pour l'affichage interface. */
    public function libelle(): string
    {
        return match ($this) {
            self::INVITATION_ENVOYEE => 'Invitation en attente',
            self::ACTIF => 'Actif',
            self::SUSPENDU => 'Suspendu',
            self::RESILIE => 'Résilié',
        };
    }

    /**
     * Indique si ce statut autorise la réception de notifications d'urgence.
     * Seul un lien ACTIF reçoit des notifications.
     */
    public function recevreNotifications(): bool
    {
        return $this === self::ACTIF;
    }

    /**
     * Indique si ce statut permet la consultation du tableau de bord patient.
     */
    public function peutConsulter(): bool
    {
        return $this === self::ACTIF;
    }

    /** Retourne toutes les valeurs string (pour validation FormRequest). */
    public static function valeurs(): array
    {
        return array_column(self::cases(), 'value');
    }
}
