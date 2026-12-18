<?php

namespace App\Models;

use App\Traits\HasUuid;
use Carbon\Carbon;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/**
 * Modèle JournalAudit
 *
 * Enregistre toutes les actions effectuées sur le système.
 * Ce modèle est en LECTURE SEULE depuis l'application :
 * les entrées sont créées uniquement via le trait EnregistrableAudit.
 *
 * CORRECTIF : La colonne 'cree_a' est un alias de CREATED_AT.
 * On doit déclarer CREATED_AT = 'cree_a' pour qu'Eloquent la gère
 * automatiquement, sinon il faut la passer manuellement à chaque create().
 *
 * @property string $id
 * @property string|null $utilisateur_id
 * @property string $action
 * @property string $table_concernee
 * @property string $enregistrement_id
 * @property string|null $anciennes_valeurs
 * @property string|null $nouvelles_valeurs
 * @property string|null $changements
 * @property string|null $adresse_ip
 * @property string|null $agent_utilisateur
 * @property Carbon $cree_a
 */
class JournalAudit extends Model
{
    use HasFactory;
    use HasUuid;

    protected $table = 'journal_audits';

    /**
     * CORRECTIF : Déclarer CREATED_AT sur 'cree_a' pour qu'Eloquent
     * gère automatiquement l'horodatage de création.
     * Sans cela, le champ 'cree_a' doit être passé manuellement (ce qui
     * est fait dans le trait, mais cette déclaration est plus robuste).
     */
    public const CREATED_AT = 'cree_a';

    public const UPDATED_AT = null; // Le journal est immuable : pas de updated_at

    protected $fillable = [
        'utilisateur_id',
        'action',
        'table_concernee',
        'enregistrement_id',
        'anciennes_valeurs',
        'nouvelles_valeurs',
        'changements',
        'adresse_ip',
        'agent_utilisateur',
        'cree_a',
    ];

    protected $casts = [
        'cree_a' => 'datetime',
    ];

    // =========================================================================
    // RELATIONS
    // =========================================================================

    public function utilisateur(): BelongsTo
    {
        return $this->belongsTo(Utilisateur::class, 'utilisateur_id');
    }
}
