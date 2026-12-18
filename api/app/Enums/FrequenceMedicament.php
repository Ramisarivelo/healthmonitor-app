<?php

namespace App\Enums;

/**
 * Enumération des fréquences de prise de médicaments.
 *
 * Standardise les fréquences pour faciliter les rappels automatiques
 * et la synchronisation avec les notifications Flutter.
 */
enum FrequenceMedicament: string
{
    case UNE_FOIS_JOUR = '1x/jour';
    case DEUX_FOIS_JOUR = '2x/jour';
    case TROIS_FOIS_JOUR = '3x/jour';
    case QUATRE_FOIS_JOUR = '4x/jour';
    case UNE_FOIS_SEMAINE = '1x/semaine';
    case DEUX_FOIS_SEMAINE = '2x/semaine';
    case UNE_FOIS_MOIS = '1x/mois';
    case AU_BESOIN = 'au besoin';
    case AUTRE = 'autre';

    public function libelle(): string
    {
        return match ($this) {
            self::UNE_FOIS_JOUR => '1 fois par jour',
            self::DEUX_FOIS_JOUR => '2 fois par jour',
            self::TROIS_FOIS_JOUR => '3 fois par jour',
            self::QUATRE_FOIS_JOUR => '4 fois par jour',
            self::UNE_FOIS_SEMAINE => '1 fois par semaine',
            self::DEUX_FOIS_SEMAINE => '2 fois par semaine',
            self::UNE_FOIS_MOIS => '1 fois par mois',
            self::AU_BESOIN => 'Au besoin',
            self::AUTRE => 'Autre (voir notes)',
        };
    }

    public static function valeurs(): array
    {
        return array_column(self::cases(), 'value');
    }
}
