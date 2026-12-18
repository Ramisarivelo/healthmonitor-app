<?php

namespace App\Enums;

/**
 * Enumération des niveaux de gravité d'une allergie.
 *
 * Classification médicale standard utilisée pour déterminer
 * l'urgence d'une réaction allergique et guider la prise en charge.
 */
enum GraviteAllergie: string
{
    /** Légère : démangeaisons, urticaire localisée */
    case LEGERE = 'legere';

    /** Modérée : urticaire généralisée, gêne respiratoire légère */
    case MODEREE = 'moderee';

    /** Sévère / Anaphylaxie : choc anaphylactique, urgence vitale */
    case SEVERE = 'severe';

    /** Inconnue : allergie documentée mais réaction non évaluée */
    case INCONNUE = 'inconnue';

    public function libelle(): string
    {
        return match ($this) {
            self::LEGERE => 'Légère',
            self::MODEREE => 'Modérée',
            self::SEVERE => 'Sévère / Anaphylaxie',
            self::INCONNUE => 'Inconnue',
        };
    }

    /**
     * Retourne la couleur associée (pour l'affichage Flutter).
     * Suit le standard des alertes médicales.
     */
    public function couleur(): string
    {
        return match ($this) {
            self::LEGERE => 'green',
            self::MODEREE => 'orange',
            self::SEVERE => 'red',
            self::INCONNUE => 'grey',
        };
    }

    public static function valeurs(): array
    {
        return array_column(self::cases(), 'value');
    }
}
