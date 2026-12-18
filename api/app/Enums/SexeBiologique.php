<?php

namespace App\Enums;

/**
 * Enumération du sexe biologique.
 *
 * Important dans un contexte médical : le sexe biologique influence
 * les valeurs normales de nombreux paramètres vitaux et les seuils d'alerte
 * (ex: hémoglobine, créatinine, fréquence cardiaque au repos...).
 */
enum SexeBiologique: string
{
    case MASCULIN = 'M';
    case FEMININ = 'F';
    case AUTRE = 'autre';

    /**
     * Retourne le libellé affiché à l'utilisateur.
     */
    public function libelle(): string
    {
        return match ($this) {
            self::MASCULIN => 'Masculin',
            self::FEMININ => 'Féminin',
            self::AUTRE => 'Autre / Non spécifié',
        };
    }

    /**
     * Retourne toutes les valeurs valides.
     */
    public static function valeurs(): array
    {
        return array_column(self::cases(), 'value');
    }
}
