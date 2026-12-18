<?php

namespace App\Models;

use App\Enums\TypeParametreVital;
use App\Traits\HasUuid;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/**
 * ============================================================
 * Modèle SeuilAlertePersonnalise
 * ============================================================
 *
 * Définit les seuils d'alerte personnalisés pour UN patient,
 * pour UN type de paramètre vital.
 *
 * Architecture des seuils (4 valeurs) :
 *
 *   |──────────|──────────────|────────────────|──────────|
 *   ↑          ↑              ↑                ↑          ↑
 *   -∞    min_urgence    min_normal      max_normal   max_urgence
 *              |              |                |          |
 *           URGENCE      AVERTISSEMENT      NORMAL    AVERTISSEMENT → URGENCE
 *
 * Logique d'évaluation du niveau d'alerte :
 *   - valeur < min_urgence                   → URGENCE
 *   - min_urgence ≤ valeur < min_normal      → AVERTISSEMENT
 *   - min_normal ≤ valeur ≤ max_normal       → NORMAL
 *   - max_normal < valeur ≤ max_urgence      → AVERTISSEMENT
 *   - valeur > max_urgence                   → URGENCE
 *
 * Un seul enregistrement par (patient, type) grâce à l'index unique.
 * Si aucun seuil personnalisé n'existe, le moteur utilise les
 * plages par défaut de l'enum TypeParametreVital.
 *
 * Pour la tension artérielle, les suffixes _primaire et _secondaire
 * correspondent à systolique et diastolique respectivement.
 *
 * @property string $id
 * @property string $patient_id
 * @property string|null $medecin_id Médecin ayant configuré les seuils
 * @property TypeParametreVital $type
 * @property float $min_urgence_primaire
 * @property float $min_normal_primaire
 * @property float $max_normal_primaire
 * @property float $max_urgence_primaire
 * @property float|null $min_urgence_secondaire (tension diastolique)
 * @property float|null $min_normal_secondaire
 * @property float|null $max_normal_secondaire
 * @property float|null $max_urgence_secondaire
 * @property bool $actif
 *                       ============================================================
 */
class SeuilAlertePersonnalise extends Model
{
    use HasFactory;
    use HasUuid;

    protected $table = 'seuils_alerte_personnalises';

    protected $fillable = [
        'patient_id',
        'medecin_id',
        'type',
        // Seuils valeur primaire
        'min_urgence_primaire',
        'min_normal_primaire',
        'max_normal_primaire',
        'max_urgence_primaire',
        // Seuils valeur secondaire (tension diastolique)
        'min_urgence_secondaire',
        'min_normal_secondaire',
        'max_normal_secondaire',
        'max_urgence_secondaire',
        'actif',
        'notes_medecin',
    ];

    protected $casts = [
        'type' => TypeParametreVital::class,
        'min_urgence_primaire' => 'float',
        'min_normal_primaire' => 'float',
        'max_normal_primaire' => 'float',
        'max_urgence_primaire' => 'float',
        'min_urgence_secondaire' => 'float',
        'min_normal_secondaire' => 'float',
        'max_normal_secondaire' => 'float',
        'max_urgence_secondaire' => 'float',
        'actif' => 'boolean',
    ];

    // ─────────────────────────────────────────────────────────────────────
    // RELATIONS
    // ─────────────────────────────────────────────────────────────────────

    public function patient(): BelongsTo
    {
        return $this->belongsTo(Utilisateur::class, 'patient_id');
    }

    public function medecin(): BelongsTo
    {
        return $this->belongsTo(Utilisateur::class, 'medecin_id');
    }
}
