<?php

namespace App\Models;

use App\Traits\HasUuid;
use Carbon\Carbon;
use Illuminate\Database\Eloquent\Model;

/**
 * ====================================================================
 * Modèle ConfigurationNotification
 * ====================================================================
 *
 * Stocke la configuration globale du système de notifications
 * de HealthMonitor. Un seul enregistrement actif (pattern Singleton).
 *
 * Aligné sur la table réelle `configurations_notification`.
 *
 * Champs :
 *   - push_active, sms_active, email_active (bool)
 *   - seuil_warning, seuil_urgent, seuil_critique (int)
 *   - delai_rappel_minutes (int)
 *   - actif (bool)
 *
 * @property string $id
 * @property bool $push_active Notifications push activées
 * @property bool $sms_active SMS activés
 * @property bool $email_active Emails activés
 * @property int $seuil_warning Seuil pour le niveau avertissement
 * @property int $seuil_urgent Seuil pour le niveau urgence
 * @property int $seuil_critique Seuil pour le niveau critique (si utilisé)
 * @property int $delai_rappel_minutes Minutes avant rappel
 * @property bool $actif Cette configuration est la courante
 * @property Carbon $created_at
 * @property Carbon $updated_at
 */
class ConfigurationNotification extends Model
{
    use HasUuid;

    protected $table = 'configurations_notification';

    protected $fillable = [
        'push_active',
        'sms_active',
        'email_active',
        'seuil_warning',
        'seuil_urgent',
        'seuil_critique',
        'delai_rappel_minutes',
        'actif',
    ];

    protected $casts = [
        'push_active' => 'boolean',
        'sms_active' => 'boolean',
        'email_active' => 'boolean',
        'seuil_warning' => 'integer',
        'seuil_urgent' => 'integer',
        'seuil_critique' => 'integer',
        'delai_rappel_minutes' => 'integer',
        'actif' => 'boolean',
    ];

    // ──────────────────────────────────────────────────────────────────
    // MÉTHODES STATIQUES — Pattern Singleton
    // ──────────────────────────────────────────────────────────────────

    /**
     * Retourne la configuration active courante.
     * Alias de courante() pour compatibilité.
     */
    public static function configurationActive(): self
    {
        return static::courante();
    }

    /**
     * ✅ CORRECTION BUG-BE-02 : Retourne la configuration active courante.
     * Crée une configuration par défaut si aucune n'existe.
     */
    public static function courante(): self
    {
        return static::where('actif', true)->first()
            ?? static::creerParDefaut();
    }

    /**
     * Crée la configuration par défaut du système.
     */
    private static function creerParDefaut(): self
    {
        return static::create([
            'push_active' => true,
            'sms_active' => false,   // Désactivé jusqu'à configuration Twilio
            'email_active' => true,
            'seuil_warning' => 1,
            'seuil_urgent' => 2,
            'seuil_critique' => 3,
            'delai_rappel_minutes' => 15,
            'actif' => true,
        ]);
    }

    /**
     * Retourne les canaux actuellement actifs.
     * Utilisé par NotificationService pour choisir les canaux à utiliser.
     */
    public function canauxActifs(): array
    {
        $canaux = [];
        if ($this->push_active) {
            $canaux[] = 'push';
        }
        if ($this->email_active) {
            $canaux[] = 'email';
        }
        if ($this->sms_active) {
            $canaux[] = 'sms';
        }

        return $canaux;
    }
}
