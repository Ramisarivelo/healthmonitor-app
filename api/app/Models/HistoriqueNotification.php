<?php

namespace App\Models;

use App\Enums\CanalNotification;
use App\Traits\HasUuid;
use Carbon\Carbon;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/**
 * ============================================================
 * Modèle HistoriqueNotification
 * ============================================================
 *
 * Trace chaque tentative d'envoi de notification pour une alerte.
 * Un seul enregistrement par (alerte, destinataire, canal).
 *
 * Permet :
 *   - L'audit : "À qui a-t-on notifié ? Quand ? Via quel canal ?"
 *   - La ré-escalade : détecter les notifications non délivrées
 *   - Les statistiques de fiabilité des canaux
 *
 * Principe SRP : ce modèle gère UNIQUEMENT la traçabilité
 * des notifications. L'envoi réel est dans NotificationService.
 *
 * @property string $id
 * @property string $alerte_id Alerte concernée
 * @property string $destinataire_id UUID du destinataire
 * @property CanalNotification $canal push | sms | email
 * @property bool $envoye Succès ou échec
 * @property string|null $erreur Message d'erreur si échec
 * @property Carbon $envoye_a Horodatage de l'envoi
 *                            ============================================================
 */
class HistoriqueNotification extends Model
{
    use HasUuid;

    protected $table = 'historiques_notifications';

    /**
     * Pas de updated_at : une notification envoyée ne se modifie pas.
     */
    public const UPDATED_AT = null;

    protected $fillable = [
        'alerte_id',
        'destinataire_id',
        'canal',
        'statut',
        'titre',
        'contenu',
        'envoye_a',
        'lu_a',
        'erreur',
    ];

    protected $casts = [
        'canal' => CanalNotification::class,
        'envoye_a' => 'datetime',
        'lu_a' => 'datetime',
    ];

    // ─────────────────────────────────────────────────────────────────────
    // RELATIONS
    // ─────────────────────────────────────────────────────────────────────

    /**
     * L'alerte pour laquelle cette notification a été envoyée.
     */
    public function alerte(): BelongsTo
    {
        return $this->belongsTo(Alerte::class, 'alerte_id');
    }

    /**
     * Le destinataire de la notification (patient, médecin ou proche).
     */
    public function destinataire(): BelongsTo
    {
        return $this->belongsTo(Utilisateur::class, 'destinataire_id');
    }
}
