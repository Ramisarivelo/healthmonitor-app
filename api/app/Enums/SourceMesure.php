<?php

namespace App\Enums;

/**
 * ============================================================
 * Enum SourceMesure
 * ============================================================
 *
 * Indique l'origine d'une mesure de paramètre vital.
 * Permet de qualifier la fiabilité et le contexte de la mesure.
 *
 * Important pour le dashboard : une mesure saisie manuellement
 * a moins de fiabilité qu'une mesure issue d'un capteur certifié.
 */
enum SourceMesure: string
{
    /** Saisie manuelle par le patient via l'application Flutter. */
    case SAISIE_MANUELLE = 'saisie_manuelle';

    /** Synchronisation depuis une montre connectée (Apple Watch, Galaxy Watch...). */
    case SMARTWATCH = 'smartwatch';

    /** Synchronisation depuis un bracelet connecté (Fitbit, Xiaomi Band...). */
    case BRACELET = 'bracelet';

    /** Glucomètre connecté (Dexcom, FreeStyle Libre...). */
    case GLUCOMETRE = 'glucometre';

    /** Oxymètre de pouls connecté. */
    case OXYMETRE = 'oxymetre';

    /** Tensiomètre connecté (Withings, Omron...). */
    case TENSIOMETRE = 'tensiometre';

    /** Thermomètre connecté. */
    case THERMOMETRE = 'thermometre';

    /** Saisie par le médecin lors d'une consultation. */
    case MEDECIN = 'medecin';

    /** Importation depuis un dossier médical externe. */
    case IMPORT_EXTERNE = 'import_externe';

    // ─────────────────────────────────────────────────────────────────────

    /** Libellé affiché dans l'interface. */
    public function libelle(): string
    {
        return match ($this) {
            self::SAISIE_MANUELLE => 'Saisie manuelle',
            self::SMARTWATCH => 'Montre connectée',
            self::BRACELET => 'Bracelet connecté',
            self::GLUCOMETRE => 'Glucomètre',
            self::OXYMETRE => 'Oxymètre de pouls',
            self::TENSIOMETRE => 'Tensiomètre',
            self::THERMOMETRE => 'Thermomètre',
            self::MEDECIN => 'Mesure médicale',
            self::IMPORT_EXTERNE => 'Import externe',
        };
    }

    /**
     * Indique si la source est un capteur automatique
     * (vs saisie manuelle susceptible d'erreur humaine).
     */
    public function estAutomatique(): bool
    {
        return in_array($this, [
            self::SMARTWATCH,
            self::BRACELET,
            self::GLUCOMETRE,
            self::OXYMETRE,
            self::TENSIOMETRE,
            self::THERMOMETRE,
        ]);
    }

    public static function valeurs(): array
    {
        return array_column(self::cases(), 'value');
    }
}
