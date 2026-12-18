<?php

namespace App\Models;

use App\Traits\EnregistrableAudit;
use App\Traits\HasUuid;
use Carbon\Carbon;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\SoftDeletes;

/**
 * Modèle Recommandation
 *
 * Représente une recommandation médicale faite par un médecin à un patient.
 *
 * Cycle de vie :
 *   ENVOYEE → VUE → ACCEPTEE / REFUSEE → REALISEE / EXPIREE
 *
 * @property string $id
 * @property string $patient_id
 * @property string $medecin_id
 * @property string $titre
 * @property string $description
 * @property string $type medicament | examen | suivi | hygiene | alimentation | activite | autre
 * @property string $priorite basse | normale | haute | urgente
 * @property string $statut envoyee | vue | acceptee | refusee | realisee | expiree
 * @property Carbon $date_recommandation
 * @property Carbon $date_echeance
 * @property string|null $notes
 * @property Carbon $vue_a
 * @property Carbon $acceptee_a
 * @property Carbon $refusee_a
 * @property Carbon $realisee_a
 * @property string|null $motif_refus
 * @property Carbon $created_at
 * @property Carbon $updated_at
 */
class Recommandation extends Model
{
    use EnregistrableAudit;
    use HasFactory;
    use HasUuid;
    use SoftDeletes;

    protected $table = 'recommandations';

    protected $fillable = [
        'patient_id',
        'medecin_id',
        'titre',
        'description',
        'type',
        'priorite',
        'statut',
        'date_recommandation',
        'date_echeance',
        'notes',
        'vue_a',
        'acceptee_a',
        'refusee_a',
        'realisee_a',
        'motif_refus',
    ];

    protected $casts = [
        'date_recommandation' => 'date',
        'date_echeance' => 'date',
        'vue_a' => 'datetime',
        'acceptee_a' => 'datetime',
        'refusee_a' => 'datetime',
        'realisee_a' => 'datetime',
    ];

    // ── Constantes pour les enums en base ──────────────────────────────────

    public const TYPE_MEDICAMENT = 'medicament';

    public const TYPE_EXAMEN = 'examen';

    public const TYPE_SUIVI = 'suivi';

    public const TYPE_HYGIENE = 'hygiene';

    public const TYPE_ALIMENTATION = 'alimentation';

    public const TYPE_ACTIVITE = 'activite';

    public const TYPE_AUTRE = 'autre';

    public const PRIORITE_BASSE = 'basse';

    public const PRIORITE_NORMALE = 'normale';

    public const PRIORITE_HAUTE = 'haute';

    public const PRIORITE_URGENTE = 'urgente';

    public const STATUT_ENVOYEE = 'envoyee';

    public const STATUT_VUE = 'vue';

    public const STATUT_ACCEPTEE = 'acceptee';

    public const STATUT_REFUSEE = 'refusee';

    public const STATUT_REALISEE = 'realisee';

    public const STATUT_EXPIREE = 'expiree';

    public static function types(): array
    {
        return [
            self::TYPE_MEDICAMENT,
            self::TYPE_EXAMEN,
            self::TYPE_SUIVI,
            self::TYPE_HYGIENE,
            self::TYPE_ALIMENTATION,
            self::TYPE_ACTIVITE,
            self::TYPE_AUTRE,
        ];
    }

    public static function priorites(): array
    {
        return [
            self::PRIORITE_BASSE,
            self::PRIORITE_NORMALE,
            self::PRIORITE_HAUTE,
            self::PRIORITE_URGENTE,
        ];
    }

    public static function statuts(): array
    {
        return [
            self::STATUT_ENVOYEE,
            self::STATUT_VUE,
            self::STATUT_ACCEPTEE,
            self::STATUT_REFUSEE,
            self::STATUT_REALISEE,
            self::STATUT_EXPIREE,
        ];
    }

    // ── Relations ────────────────────────────────────────────────────────────

    public function patient(): BelongsTo
    {
        return $this->belongsTo(Utilisateur::class, 'patient_id');
    }

    public function medecin(): BelongsTo
    {
        return $this->belongsTo(Utilisateur::class, 'medecin_id');
    }

    // ── Accesseurs ──────────────────────────────────────────────────────────

    public function getTypeLabelAttribute(): string
    {
        return match ($this->type) {
            self::TYPE_MEDICAMENT => '💊 Médicament',
            self::TYPE_EXAMEN => '🔬 Examen',
            self::TYPE_SUIVI => '📋 Suivi',
            self::TYPE_HYGIENE => '🧼 Hygiène',
            self::TYPE_ALIMENTATION => '🥗 Alimentation',
            self::TYPE_ACTIVITE => '🏃 Activité',
            default => '📌 Autre',
        };
    }

    public function getPrioriteLabelAttribute(): string
    {
        return match ($this->priorite) {
            self::PRIORITE_BASSE => 'Basse',
            self::PRIORITE_NORMALE => 'Normale',
            self::PRIORITE_HAUTE => 'Haute',
            self::PRIORITE_URGENTE => '⚠️ Urgente',
            default => 'Normale',
        };
    }

    public function getStatutLabelAttribute(): string
    {
        return match ($this->statut) {
            self::STATUT_ENVOYEE => '📨 Envoyée',
            self::STATUT_VUE => '👁️ Vue',
            self::STATUT_ACCEPTEE => '✅ Acceptée',
            self::STATUT_REFUSEE => '❌ Refusée',
            self::STATUT_REALISEE => '✔️ Réalisée',
            self::STATUT_EXPIREE => '⏰ Expirée',
            default => $this->statut,
        };
    }

    public function getEstActiveAttribute(): bool
    {
        return ! in_array($this->statut, [
            self::STATUT_REFUSEE,
            self::STATUT_REALISEE,
            self::STATUT_EXPIREE,
        ]);
    }

    public function getEstUrgenteAttribute(): bool
    {
        return $this->priorite === self::PRIORITE_URGENTE;
    }

    public function getJoursRestantsAttribute(): ?int
    {
        if (! $this->date_echeance) {
            return null;
        }
        $diff = now()->startOfDay()->diffInDays($this->date_echeance, false);

        return $diff >= 0 ? $diff : null;
    }

    public function getEstExpireeAttribute(): bool
    {
        return $this->date_echeance && $this->date_echeance->isPast()
            && $this->statut !== self::STATUT_REALISEE;
    }

    // ── Scopes ──────────────────────────────────────────────────────────────

    public function scopeActives($query)
    {
        return $query->whereIn('statut', [
            self::STATUT_ENVOYEE,
            self::STATUT_VUE,
            self::STATUT_ACCEPTEE,
        ]);
    }

    public function scopePourPatient($query, string $patientId)
    {
        return $query->where('patient_id', $patientId);
    }

    public function scopePourMedecin($query, string $medecinId)
    {
        return $query->where('medecin_id', $medecinId);
    }

    public function scopeParPriorite($query)
    {
        return $query->orderByRaw("
            CASE priorite
                WHEN 'urgente' THEN 1
                WHEN 'haute'   THEN 2
                WHEN 'normale' THEN 3
                WHEN 'basse'   THEN 4
                ELSE 5
            END
        ");
    }

    public function scopeUrgentes($query)
    {
        return $query->where('priorite', self::PRIORITE_URGENTE);
    }
}
