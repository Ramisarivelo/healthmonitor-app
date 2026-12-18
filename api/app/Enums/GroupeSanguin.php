<?php

namespace App\Enums;

/**
 * Enumération des groupes sanguins selon le système ABO + Rhésus.
 *
 * Principe POO : Encapsulation des constantes médicales dans un Enum typé.
 * Avantages :
 * - Empêche les valeurs invalides en base de données
 * - Autocomplétion IDE
 * - Cohérence entre validation et modèle
 */
enum GroupeSanguin: string
{
    case A_POSITIF = 'A+';
    case A_NEGATIF = 'A-';
    case B_POSITIF = 'B+';
    case B_NEGATIF = 'B-';
    case AB_POSITIF = 'AB+';
    case AB_NEGATIF = 'AB-';
    case O_POSITIF = 'O+';
    case O_NEGATIF = 'O-';

    /**
     * Retourne le libellé complet du groupe sanguin.
     */
    public function libelle(): string
    {
        return match ($this) {
            self::A_POSITIF => 'Groupe A Rhésus positif (A+)',
            self::A_NEGATIF => 'Groupe A Rhésus négatif (A-)',
            self::B_POSITIF => 'Groupe B Rhésus positif (B+)',
            self::B_NEGATIF => 'Groupe B Rhésus négatif (B-)',
            self::AB_POSITIF => 'Groupe AB Rhésus positif (AB+) — Receveur universel',
            self::AB_NEGATIF => 'Groupe AB Rhésus négatif (AB-)',
            self::O_POSITIF => 'Groupe O Rhésus positif (O+)',
            self::O_NEGATIF => 'Groupe O Rhésus négatif (O-) — Donneur universel',
        };
    }

    /**
     * Indique si ce groupe est Rhésus positif.
     */
    public function estRhesusPositif(): bool
    {
        return str_ends_with($this->value, '+');
    }

    /**
     * Retourne la lettre ABO du groupe (A, B, AB, O).
     */
    public function groupeABO(): string
    {
        return rtrim($this->value, '+-');
    }

    /**
     * Retourne tous les groupes sanguins valides (pour validation).
     */
    public static function valeurs(): array
    {
        return array_column(self::cases(), 'value');
    }

    /**
     * Retourne un tableau [valeur => libellé] pour les formulaires.
     */
    public static function optionsFormulaire(): array
    {
        $options = [];
        foreach (self::cases() as $case) {
            $options[$case->value] = $case->libelle();
        }

        return $options;
    }
}
