<?php

namespace App\Enums;

/**
 * ============================================================
 * Enum NiveauAlerte
 * ============================================================
 *
 * Classifie la sévérité d'une alerte médicale déclenchée
 * lorsqu'un paramètre vital sort de sa plage normale.
 *
 * ⚠️ ALIGNEMENT BASE DE DONNÉES :
 * Les valeurs sont strictement limitées à celles autorisées par
 * le CHECK constraint de la table `alertes` :
 *   ('normal', 'avertissement', 'urgence')
 *
 * La valeur 'critique' n'est pas présente car elle n'est pas
 * supportée par la contrainte SQL actuelle. Pour une criticité
 * extrême, le niveau 'urgence' est utilisé avec des règles de
 * notification plus fortes.
 *
 * Utilisé par :
 *  - le modèle Alerte (niveau de l'alerte stockée)
 *  - le service DashboardService (calcul temps réel)
 *  - le service AlerteService (notification selon niveau)
 *  - l'interface Flutter (couleur et comportement de l'alerte)
 */
enum NiveauAlerte: string
{
    /**
     * Normal : tous les paramètres sont dans les plages acceptables.
     * Aucune action requise.
     */
    case NORMAL = 'normal';

    /**
     * Avertissement : paramètre hors plage normale mais non critique.
     * Notification discrète au patient et au médecin.
     * Action recommandée sous 24h.
     */
    case AVERTISSEMENT = 'avertissement'; // anciennement WARNING

    /**
     * Urgence : paramètre à un niveau potentiellement dangereux.
     * Notification immédiate au patient, médecin et famille.
     * Action requise immédiatement.
     */
    case URGENT = 'urgence';

    // ─────────────────────────────────────────────────────────────────────

    /** Libellé pour l'affichage utilisateur. */
    public function libelle(): string
    {
        return match ($this) {
            self::NORMAL => 'Normal',
            self::AVERTISSEMENT => 'Avertissement',
            self::URGENT => 'Urgence',
        };
    }

    /**
     * Couleur hex associée (norme médicale feux tricolores).
     * Utilisée par Flutter pour la mise en forme des cartes de mesure.
     */
    public function couleurHex(): string
    {
        return match ($this) {
            self::NORMAL => '#4CAF50',  // Vert
            self::AVERTISSEMENT => '#FF9800',  // Orange
            self::URGENT => '#F44336',  // Rouge
        };
    }

    /**
     * Alias de couleurHex() pour rétrocompatibilité.
     */
    public function couleur(): string
    {
        return $this->couleurHex();
    }

    /**
     * Indique si ce niveau requiert une notification push immédiate.
     */
    public function requiertNotificationImmediate(): bool
    {
        return $this === self::URGENT;
    }

    /**
     * Indique si ce niveau déclenche une notification (quel que soit son niveau d'urgence).
     */
    public function declencheNotification(): bool
    {
        return $this !== self::NORMAL;
    }

    /**
     * Indique si ce niveau doit notifier la famille.
     * Pour ce système, seule l'urgence notifie la famille.
     */
    public function notifierFamille(): bool
    {
        return $this === self::URGENT;
    }

    /**
     * Priorité numérique (utile pour tri et comparaison).
     */
    public function priorite(): int
    {
        return match ($this) {
            self::NORMAL => 0,
            self::AVERTISSEMENT => 1,
            self::URGENT => 2,
        };
    }

    /**
     * Retourne toutes les valeurs possibles sous forme de tableau.
     */
    public static function valeurs(): array
    {
        return array_column(self::cases(), 'value');
    }
}
