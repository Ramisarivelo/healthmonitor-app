<?php

namespace App\Traits;

use Illuminate\Support\Str;

/**
 * Trait HasUuid
 *
 * Injecte automatiquement un UUID v4 comme clé primaire lors de la création
 * de tout modèle qui l'utilise.
 *
 * Avantages de l'UUID vs auto-increment :
 * - Identifiants non prédictibles (sécurité médicale)
 * - Fusion de données multi-instances sans collision
 * - Compatible avec la Row Level Security (RLS) de Supabase
 */
trait HasUuid
{
    /**
     * Initialise le trait lors du boot du modèle Eloquent.
     * Laravel appelle automatiquement toutes les méthodes boot{TraitName}().
     */
    public static function bootHasUuid(): void
    {
        static::creating(function ($model) {
            if (empty($model->{$model->getKeyName()})) {
                $model->{$model->getKeyName()} = (string) Str::uuid();
            }
        });
    }

    /**
     * Indique à Eloquent que la clé primaire n'est PAS auto-incrémentée.
     */
    public function getIncrementing(): bool
    {
        return false;
    }

    /**
     * Indique le type de la clé primaire : 'string' et non 'int'.
     */
    public function getKeyType(): string
    {
        return 'string';
    }
}
