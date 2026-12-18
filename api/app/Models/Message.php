<?php

// api/app/Models/Message.php

namespace App\Models;

use App\Traits\HasUuid;
use Carbon\Carbon;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\SoftDeletes;

/**
 * @property string $id
 * @property string $expediteur_id
 * @property string $destinataire_id
 * @property string $conversation_id
 * @property string $contenu
 * @property bool $est_lu
 * @property Carbon|null $lu_a
 * @property Carbon $created_at
 * @property Carbon $updated_at
 * @property Carbon|null $deleted_at
 */
class Message extends Model
{
    use HasUuid, SoftDeletes;

    protected $fillable = [
        'expediteur_id',
        'destinataire_id',
        'conversation_id',
        'contenu',
        'est_lu',
        'lu_a',
    ];

    protected $casts = [
        'est_lu' => 'boolean',
        'lu_a' => 'datetime',
    ];

    // ─── Relations ────────────────────────────────────────────────────────────

    public function expediteur(): BelongsTo
    {
        return $this->belongsTo(Utilisateur::class, 'expediteur_id');
    }

    public function destinataire(): BelongsTo
    {
        return $this->belongsTo(Utilisateur::class, 'destinataire_id');
    }

    public function conversation(): BelongsTo
    {
        return $this->belongsTo(Conversation::class, 'conversation_id');
    }

    // ─── Scopes ───────────────────────────────────────────────────────────────

    public function scopeNonLusPourDestinataire($query, string $destinataireId)
    {
        return $query->where('destinataire_id', $destinataireId)
            ->where('est_lu', false);
    }

    public function scopePourConversation($query, string $conversationId)
    {
        return $query->where('conversation_id', $conversationId);
    }

    // ─── Méthodes métier ──────────────────────────────────────────────────────

    public function marquerCommeLu(): void
    {
        $this->update([
            'est_lu' => true,
            'lu_a' => now(),
        ]);
    }
}
