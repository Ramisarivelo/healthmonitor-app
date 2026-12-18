<?php

namespace App\Enums;

/**
 * Enumération des liens de parenté possibles entre un patient et un proche.
 */
enum LienParente: string
{
    case PARENT = 'parent';
    case ENFANT = 'enfant';
    case CONJOINT = 'conjoint';
    case FRATRIE = 'fratrie';
    case AMI = 'ami';
    case AUTRE = 'autre';

    public function libelle(): string
    {
        return match ($this) {
            self::PARENT => 'Parent',
            self::ENFANT => 'Enfant',
            self::CONJOINT => 'Conjoint(e)',
            self::FRATRIE => 'Frère / Sœur',
            self::AMI => 'Ami(e)',
            self::AUTRE => 'Autre',
        };
    }

    public static function valeurs(): array
    {
        return array_column(self::cases(), 'value');
    }
}
