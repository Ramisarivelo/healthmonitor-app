<?php

namespace App\Models;

use App\Traits\HasUuid;
use Carbon\Carbon;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/**
 * Modèle TokenReinitialisation
 *
 * Gère les tokens temporaires pour la réinitialisation de mot de passe.
 * Chaque token est à usage unique et expire après 60 minutes.
 *
 * Sécurité :
 * - Le token est haché (bcrypt), jamais stocké en clair
 * - Expiration automatique
 * - Usage unique : invalidé après utilisation
 *
 * @property string $id
 * @property string $utilisateur_id
 * @property string $token_hache
 * @property Carbon $expire_a
 * @property bool $utilise
 */
class TokenReinitialisation extends Model
{
    use HasUuid;

    protected $table = 'tokens_reinitialisation';

    protected $fillable = [
        'utilisateur_id',
        'token_hache',
        'expire_a',
        'utilise',
    ];

    protected $casts = [
        'expire_a' => 'datetime',
        'utilise' => 'boolean',
    ];

    // =========================================================================
    // RELATIONS
    // =========================================================================

    public function utilisateur(): BelongsTo
    {
        return $this->belongsTo(Utilisateur::class, 'utilisateur_id');
    }

    // =========================================================================
    // MÉTHODES MÉTIER
    // =========================================================================

    /**
     * Vérifie si ce token est encore valide (non expiré et non utilisé).
     */
    public function estValide(): bool
    {
        return ! $this->utilise && $this->expire_a->isFuture();
    }

    /**
     * Marque le token comme utilisé pour empêcher sa réutilisation.
     */
    public function invalider(): void
    {
        $this->update(['utilise' => true]);
    }
}
