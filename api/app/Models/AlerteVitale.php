<?php

namespace App\Models;

use App\Enums\NiveauAlerte;
use App\Enums\TypeParametreVital;
use App\Traits\HasUuid;
use Carbon\Carbon;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/**
 * ============================================================
 * Modèle AlerteVitale
 * ============================================================
 *
 * Représente une alerte déclenchée lorsqu'une mesure vitale
 * dépasse un seuil d'alerte (défaut ou personnalisé).
 *
 * Cycle de vie d'une alerte :
 *  1. DECLENCHEE  → mesure hors seuil détectée
 *  2. NOTIFIEE    → notification envoyée (push / SMS / email)
 *  3. VUE         → le patient/médecin a ouvert l'alerte
 *  4. TRAITEE     → action prise, alerte résolue manuellement
 *  5. IGNOREE     → marquée comme faux positif
 *
 * @property string $id
 * @property string $patient_id
 * @property string $mesure_vitale_id Mesure ayant déclenché l'alerte
 * @property TypeParametreVital $type_parametre
 * @property float $valeur_mesure Valeur au moment du déclenchement
 * @property NiveauAlerte $niveau
 * @property float $seuil_min Seuil plancher configuré
 * @property float $seuil_max Seuil plafond configuré
 * @property string $statut declenchee|notifiee|vue|traitee|ignoree
 * @property string|null $message_alerte Message personnalisé ou généré
 * @property bool $notifie_patient Notification push envoyée au patient
 * @property bool $notifie_medecin Notification envoyée au médecin
 * @property bool $notifie_famille Notification envoyée à la famille
 * @property string|null $notes_traitement Notes saisies lors de la résolution
 * @property Carbon|null $vue_a Date/heure de lecture
 * @property Carbon|null $traitee_a Date/heure de résolution
 * @property Carbon $created_at
 */
class AlerteVitale extends Model
{
    use HasFactory;
    use HasUuid;

    protected $table = 'alertes_vitales';

    /** Une alerte est immuable une fois créée (hormis le statut). */
    public const UPDATED_AT = null;

    protected $fillable = [
        'patient_id',
        'mesure_vitale_id',
        'type_parametre',
        'valeur_mesure',
        'niveau',
        'seuil_min',
        'seuil_max',
        'statut',
        'message_alerte',
        'notifie_patient',
        'notifie_medecin',
        'notifie_famille',
        'notes_traitement',
        'vue_a',
        'traitee_a',
    ];

    protected $casts = [
        'type_parametre' => TypeParametreVital::class,
        'niveau' => NiveauAlerte::class,
        'valeur_mesure' => 'float',
        'seuil_min' => 'float',
        'seuil_max' => 'float',
        'notifie_patient' => 'boolean',
        'notifie_medecin' => 'boolean',
        'notifie_famille' => 'boolean',
        'vue_a' => 'datetime',
        'traitee_a' => 'datetime',
    ];

    // Constantes de statut (évite les magic strings dans le code)
    public const STATUT_DECLENCHEE = 'declenchee';

    public const STATUT_NOTIFIEE = 'notifiee';

    public const STATUT_VUE = 'vue';

    public const STATUT_TRAITEE = 'traitee';

    public const STATUT_IGNOREE = 'ignoree';

    // =========================================================================
    // RELATIONS
    // =========================================================================

    /** Le patient concerné par l'alerte. */
    public function patient(): BelongsTo
    {
        return $this->belongsTo(Utilisateur::class, 'patient_id');
    }

    /** La mesure qui a déclenché cette alerte. */
    public function mesureVitale(): BelongsTo
    {
        return $this->belongsTo(MesureVitale::class, 'mesure_vitale_id');
    }

    // =========================================================================
    // ACCESSEURS
    // =========================================================================

    /**
     * Indique si l'alerte est encore active (non résolue).
     * Accessible via $alerte->est_active
     */
    public function getEstActiveAttribute(): bool
    {
        return ! in_array($this->statut, [
            self::STATUT_TRAITEE,
            self::STATUT_IGNOREE,
        ]);
    }

    /**
     * Retourne le message d'alerte généré automatiquement si vide.
     * Accessible via $alerte->message_complet
     */
    public function getMessageCompletAttribute(): string
    {
        if ($this->message_alerte) {
            return $this->message_alerte;
        }

        $direction = $this->valeur_mesure > $this->seuil_max ? 'élevée' : 'basse';

        return sprintf(
            '%s %s : valeur trop %s (%s %s). Plage normale : %s - %s %s.',
            $this->niveau->libelle(),
            $this->type_parametre->libelle(),
            $direction,
            $this->valeur_mesure,
            $this->type_parametre->unite(),
            $this->seuil_min,
            $this->seuil_max,
            $this->type_parametre->unite()
        );
    }

    // =========================================================================
    // SCOPES
    // =========================================================================

    /** Scope : alertes non résolues. */
    public function scopeActives($query)
    {
        return $query->whereNotIn('statut', [
            self::STATUT_TRAITEE,
            self::STATUT_IGNOREE,
        ]);
    }

    /** Scope : alertes non lues. */
    public function scopeNonLues($query)
    {
        return $query->whereIn('statut', [
            self::STATUT_DECLENCHEE,
            self::STATUT_NOTIFIEE,
        ]);
    }

    /** Scope : alertes urgentes ou critiques. */
    public function scopeUrgentes($query)
    {
        return $query->whereIn('niveau', [
            NiveauAlerte::URGENT->value,
        ]);
    }
}
