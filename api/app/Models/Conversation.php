<?php

// api/app/Models/Conversation.php

namespace App\Models;

use App\Traits\HasUuid;
use Carbon\Carbon;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

/**
 * @property string $id
 * @property string $patient_id
 * @property string $medecin_id
 * @property string|null $dernier_message
 * @property Carbon|null $dernier_message_at
 * @property Carbon $created_at
 * @property Carbon $updated_at
 * @property Carbon|null $deleted_at
 */
class Conversation extends Model
{
    use HasUuid, SoftDeletes;

    protected $fillable = [
        'patient_id',
        'medecin_id',
        'dernier_message',
        'dernier_message_at',
    ];

    protected $casts = [
        'dernier_message_at' => 'datetime',
    ];

    // ─── Relations ────────────────────────────────────────────────────────────

    public function patient(): BelongsTo
    {
        return $this->belongsTo(Utilisateur::class, 'patient_id');
    }

    public function medecin(): BelongsTo
    {
        return $this->belongsTo(Utilisateur::class, 'medecin_id');
    }

    public function messages(): HasMany
    {
        return $this->hasMany(Message::class, 'conversation_id');
    }

    // ─── Scopes ───────────────────────────────────────────────────────────────

    public function scopePourUtilisateur($query, string $utilisateurId)
    {
        return $query->where(function ($q) use ($utilisateurId) {
            $q->where('patient_id', $utilisateurId)
                ->orWhere('medecin_id', $utilisateurId);
        });
    }

    public function scopeAvecNonLus($query, string $utilisateurId)
    {
        return $query->whereHas('messages', function ($q) use ($utilisateurId) {
            $q->where('destinataire_id', $utilisateurId)
                ->where('est_lu', false);
        });
    }

    // ─── Méthodes métier ──────────────────────────────────────────────────────

    public function marquerCommeLu(string $utilisateurId): int
    {
        return $this->messages()
            ->where('destinataire_id', $utilisateurId)
            ->where('est_lu', false)
            ->update([
                'est_lu' => true,
                'lu_a' => now(),
            ]);
    }

    public function compterNonLus(string $utilisateurId): int
    {
        return $this->messages()
            ->where('destinataire_id', $utilisateurId)
            ->where('est_lu', false)
            ->count();
    }

    public function mettreAJourDernierMessage(Message $message): void
    {
        $this->update([
            'dernier_message' => $message->contenu,
            'dernier_message_at' => $message->created_at,
        ]);
    }
}
