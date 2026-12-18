<?php

namespace App\Models;

use App\Enums\GraviteAllergie;
use App\Traits\EnregistrableAudit;
use App\Traits\HasUuid;
use Carbon\Carbon;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\SoftDeletes;

/**
 * Modèle Allergie
 *
 * Représente une allergie connue du patient.
 * Les allergies sévères (anaphylaxie) déclenchent des alertes d'urgence
 * immédiates dans l'application Flutter.
 *
 * Types d'allergies gérés :
 * - Médicamenteuse (ex: Pénicilline → anaphylaxie)
 * - Alimentaire (ex: arachides, fruits de mer)
 * - Environnementale (ex: pollen, acariens)
 * - Dermatologique (ex: latex, nickel)
 * - Autre
 *
 * @property string $id
 * @property string $profil_medical_id
 * @property string $substance Substance allergène (ex: "Pénicilline", "Arachides")
 * @property string $type_allergie medicament | alimentaire | environnementale | autre
 * @property GraviteAllergie $gravite Niveau de gravité de la réaction
 * @property string|null $symptomes Description des symptômes observés
 * @property string|null $traitement_urgence Conduite à tenir en cas de réaction
 * @property bool $porte_bracelet_alerte Le patient porte-t-il un bracelet d'alerte ?
 * @property Carbon|null $date_decouverte Date de découverte de l'allergie
 * @property bool $confirmee_test Allergie confirmée par test médical ?
 * @property string|null $notes
 */
class Allergie extends Model
{
    use EnregistrableAudit;
    use HasFactory;
    use HasUuid;
    use SoftDeletes;

    protected $table = 'allergies';

    protected $fillable = [
        'profil_medical_id',
        'substance',
        'type_allergie',        // medicament | alimentaire | environnementale | dermatologique | autre
        'gravite',
        'symptomes',            // Description libre des symptômes (urticaire, dyspnée, choc...)
        'traitement_urgence',   // Conduite à tenir (ex: "Injecter EpiPen, appeler le 15")
        'porte_bracelet_alerte',
        'date_decouverte',
        'confirmee_test',       // Confirmée par prick-test, RAST, patch-test...
        'notes',
    ];

    protected $casts = [
        'gravite' => GraviteAllergie::class,
        'date_decouverte' => 'date',
        'porte_bracelet_alerte' => 'boolean',
        'confirmee_test' => 'boolean',
    ];

    // =========================================================================
    // RELATIONS
    // =========================================================================

    public function profilMedical(): BelongsTo
    {
        return $this->belongsTo(ProfilMedical::class, 'profil_medical_id');
    }

    // =========================================================================
    // ACCESSEURS
    // =========================================================================

    /**
     * Indique si cette allergie nécessite une alerte d'urgence immédiate.
     * Critère : gravité sévère ET/OU présence d'un traitement d'urgence défini.
     *
     * Accessible via $allergie->est_urgence
     */
    public function getEstUrgenceAttribute(): bool
    {
        return $this->gravite === GraviteAllergie::SEVERE
            || ! is_null($this->traitement_urgence);
    }

    /**
     * Retourne la couleur d'alerte pour l'interface Flutter.
     * Accessible via $allergie->couleur_alerte
     */
    public function getCouleurAlerteAttribute(): string
    {
        return $this->gravite->couleur();
    }

    // =========================================================================
    // SCOPES
    // =========================================================================

    /** Scope : uniquement les allergies sévères */
    public function scopeSeveres($query)
    {
        return $query->where('gravite', GraviteAllergie::SEVERE->value);
    }

    /** Scope : allergies médicamenteuses (crucial pour les prescriptions) */
    public function scopeMedicamenteuses($query)
    {
        return $query->where('type_allergie', 'medicament');
    }

    /** Scope : allergies confirmées par test médical */
    public function scopeConfirmees($query)
    {
        return $query->where('confirmee_test', true);
    }
}
