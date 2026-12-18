<?php

namespace App\Models;

use App\Enums\TypeParametreVital;
use App\Traits\EnregistrableAudit;
use App\Traits\HasUuid;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\SoftDeletes;

/**
 * ============================================================
 * Modèle AlertePersonnalisee
 * ============================================================
 *
 * Seuils d'alerte personnalisés définis par le médecin
 * pour un patient spécifique et un paramètre vital donné.
 *
 * Exemple : un patient hypertendu traité peut avoir des seuils
 * de tension différents des valeurs OMS standard.
 *
 * Principe de priorité :
 *  1. Seuil personnalisé (ce modèle) → PRIORITAIRE
 *  2. Seuil par défaut TypeParametreVital::seuilsDefaut()
 *
 * @property string $id
 * @property string $patient_id
 * @property string $medecin_id Médecin ayant défini ces seuils
 * @property TypeParametreVital $type_parametre
 * @property float $seuil_warning_min Plancher avertissement
 * @property float $seuil_warning_max Plafond avertissement
 * @property float $seuil_urgent_min Plancher urgence
 * @property float $seuil_urgent_max Plafond urgence
 * @property float $seuil_critique_min Plancher critique
 * @property float $seuil_critique_max Plafond critique
 * @property bool $actif Activer/désactiver sans supprimer
 * @property string|null $justification Raison médicale de la personnalisation
 */
class AlertePersonnalisee extends Model
{
    use EnregistrableAudit;
    use HasFactory;
    use HasUuid;
    use SoftDeletes;

    protected $table = 'alertes_personnalisees';

    protected $fillable = [
        'patient_id',
        'medecin_id',
        'type_parametre',
        'seuil_warning_min',
        'seuil_warning_max',
        'seuil_urgent_min',
        'seuil_urgent_max',
        'seuil_critique_min',
        'seuil_critique_max',
        'actif',
        'justification',
    ];

    protected $casts = [
        'type_parametre' => TypeParametreVital::class,
        'seuil_warning_min' => 'float',
        'seuil_warning_max' => 'float',
        'seuil_urgent_min' => 'float',
        'seuil_urgent_max' => 'float',
        'seuil_critique_min' => 'float',
        'seuil_critique_max' => 'float',
        'actif' => 'boolean',
    ];

    // =========================================================================
    // RELATIONS
    // =========================================================================

    public function patient(): BelongsTo
    {
        return $this->belongsTo(Utilisateur::class, 'patient_id');
    }

    public function medecin(): BelongsTo
    {
        return $this->belongsTo(Utilisateur::class, 'medecin_id');
    }

    // =========================================================================
    // ACCESSEURS
    // =========================================================================

    /**
     * Retourne les seuils sous forme de tableau structuré
     * identique à TypeParametreVital::seuilsDefaut().
     * Permet une utilisation uniforme dans AlerteService.
     *
     * Accessible via $alerte->seuils_structures
     */
    public function getSeuilsStructuresAttribute(): array
    {
        return [
            'warning' => ['min' => $this->seuil_warning_min,  'max' => $this->seuil_warning_max],
            'urgence' => ['min' => $this->seuil_urgent_min,   'max' => $this->seuil_urgent_max],
            'critique' => ['min' => $this->seuil_critique_min, 'max' => $this->seuil_critique_max],
        ];
    }

    // =========================================================================
    // SCOPES
    // =========================================================================

    public function scopeActifs($query)
    {
        return $query->where('actif', true);
    }

    public function scopePourType($query, TypeParametreVital $type)
    {
        return $query->where('type_parametre', $type->value);
    }
}
