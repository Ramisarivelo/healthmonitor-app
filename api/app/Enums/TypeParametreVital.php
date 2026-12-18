<?php

namespace App\Enums;

/**
 * ============================================================
 * Enum TypeParametreVital
 * ============================================================
 *
 * Énumère tous les types de paramètres vitaux surveillés
 * par le système HealthMonitor.
 *
 * Chaque case porte :
 *  - une unité de mesure médicale standard
 *  - des seuils d'alerte OMS / guidelines cliniques
 *  - un libellé francophone pour l'affichage Flutter
 *  - une icône Material Design associée
 *
 * Principe POO : encapsulation des constantes médicales dans
 * un Enum typé (PHP 8.1) pour éviter les "magic strings" et
 * garantir la cohérence entre validation, modèle et UI.
 */
enum TypeParametreVital: string
{
    // ── Paramètres cardiovasculaires ──────────────────────────────────────
    case FREQUENCE_CARDIAQUE = 'frequence_cardiaque';   // bpm
    case TENSION_ARTERIELLE = 'tension_arterielle';    // mmHg

    // ── Paramètres respiratoires ──────────────────────────────────────────
    case SPO2 = 'spo2';                  // %

    // ── Paramètres thermiques & métaboliques ──────────────────────────────
    case TEMPERATURE = 'temperature';           // °C
    case GLYCEMIE = 'glycemie';              // mmol/L ou mg/dL

    // ─────────────────────────────────────────────────────────────────────
    // MÉTADONNÉES PAR TYPE
    // ─────────────────────────────────────────────────────────────────────

    /** Libellé francophone affiché dans l'interface Flutter. */
    public function libelle(): string
    {
        return match ($this) {
            self::FREQUENCE_CARDIAQUE => 'Fréquence cardiaque',
            self::TENSION_ARTERIELLE => 'Tension artérielle',
            self::SPO2 => 'Saturation en oxygène (SpO₂)',
            self::TEMPERATURE => 'Température corporelle',
            self::GLYCEMIE => 'Glycémie',
        };
    }

    /** Unité de mesure médicale standard. */
    public function unite(): string
    {
        return match ($this) {
            self::FREQUENCE_CARDIAQUE => 'bpm',
            self::TENSION_ARTERIELLE => 'mmHg',
            self::SPO2 => '%',
            self::TEMPERATURE => '°C',
            self::GLYCEMIE => 'mmol/L',
        };
    }

    /**
     * Seuils d'alerte OMS / guidelines cliniques pour adulte sain.
     *
     * Structure :
     *  - normal   : [min, max] plage normale
     *  - warning  : [min, max] plage d'avertissement (hors normal mais pas critique)
     *  - critical : seuils déclenchant une alerte urgence
     *
     * Ces seuils sont les seuils PAR DÉFAUT.
     * Le médecin peut les personnaliser via AlertePersonnalisee.
     */
    public function seuilsDefaut(): array
    {
        return match ($this) {
            self::FREQUENCE_CARDIAQUE => [
                'normal' => ['min' => 60,  'max' => 100],
                'warning' => ['min' => 50,  'max' => 120],
                'critical' => ['min' => 40,  'max' => 150],
            ],
            self::TENSION_ARTERIELLE => [
                'normal' => ['min' => 90,  'max' => 120],
                'warning' => ['min' => 80,  'max' => 140],
                'critical' => ['min' => 70,  'max' => 180],
                'secondaire_normal' => ['min' => 60,  'max' => 80],
                'secondaire_warning' => ['min' => 50,  'max' => 90],
                'secondaire_critical' => ['min' => 40,  'max' => 120],
            ],
            self::SPO2 => [
                'normal' => ['min' => 95,  'max' => 100],
                'warning' => ['min' => 90,  'max' => 95],
                'critical' => ['min' => 0,   'max' => 90],
            ],
            self::TEMPERATURE => [
                'normal' => ['min' => 36.1, 'max' => 37.2],
                'warning' => ['min' => 35.5, 'max' => 38.5],
                'critical' => ['min' => 35.0, 'max' => 40.0],
            ],
            self::GLYCEMIE => [
                'normal' => ['min' => 3.9, 'max' => 7.8],
                'warning' => ['min' => 3.0, 'max' => 11.0],
                'critical' => ['min' => 2.5, 'max' => 15.0],
            ],
        };
    }

    /** Icône Material Design pour l'interface Flutter. */
    public function icone(): string
    {
        return match ($this) {
            self::FREQUENCE_CARDIAQUE => 'favorite',
            self::TENSION_ARTERIELLE => 'speed',
            self::SPO2 => 'air',
            self::TEMPERATURE => 'thermostat',
            self::GLYCEMIE => 'water_drop',
        };
    }

    /** Indique si ce type nécessite deux valeurs (primaire et secondaire). */
    public function isBiValeur(): bool
    {
        return $this->estBiValeur();
    }

    /** Indique si ce type nécessite deux valeurs (primaire et secondaire). */
    public function estBiValeur(): bool
    {
        return $this === self::TENSION_ARTERIELLE;
    }

    /** Retourne toutes les valeurs string (pour validation FormRequest). */
    public static function valeurs(): array
    {
        return array_column(self::cases(), 'value');
    }

    /** Retourne les plages normales par défaut sous un format attendu par le moteur d'alerte. */
    public function plagesNormalesParDefaut(): array
    {
        $seuils = $this->seuilsDefaut();

        $plages = [
            'primaire' => [
                'min' => $seuils['normal']['min'],
                'max' => $seuils['normal']['max'],
            ],
        ];

        if ($this->estBiValeur() && isset($seuils['secondaire_normal'])) {
            $plages['secondaire'] = [
                'min' => $seuils['secondaire_normal']['min'],
                'max' => $seuils['secondaire_normal']['max'],
            ];
        }

        return $plages;
    }
}
