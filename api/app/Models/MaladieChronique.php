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
 * Modèle MaladieChronique
 *
 * Représente une maladie chronique diagnostiquée pour un patient.
 * Stockée en table dédiée (et non en JSONB) pour :
 * - Permettre des requêtes médicales (ex: tous patients diabétiques)
 * - Tracer individuellement chaque ajout/modification
 * - Permettre des statistiques épidémiologiques
 *
 * @property string $id
 * @property string $profil_medical_id
 * @property string $nom Nom de la maladie (ex: "Diabète type 2")
 * @property string|null $code_cim10 Code CIM-10 international (ex: "E11")
 * @property string|null $description Description clinique personnalisée
 * @property Carbon|null $date_diagnostic Date du premier diagnostic
 * @property bool $actif True = maladie toujours active
 * @property string|null $medecin_diagnostiqueur Médecin ayant posé le diagnostic
 * @property string|null $notes Notes cliniques complémentaires
 * @property Carbon $created_at
 * @property Carbon $updated_at
 * @property Carbon|null $deleted_at
 */
class MaladieChronique extends Model
{
    use EnregistrableAudit;
    use HasFactory;
    use HasUuid;
    use SoftDeletes;

    protected $table = 'maladies_chroniques';

    protected $fillable = [
        'profil_medical_id',
        'nom',
        'code_cim10',           // Classification Internationale des Maladies, 10e révision
        'description',
        'date_diagnostic',
        'actif',
        'medecin_diagnostiqueur',
        'notes',
        'severite',             // 'legere' | 'moderee' | 'severe'
        'sous_controle',        // True si stabilisée par traitement
    ];

    protected $casts = [
        'date_diagnostic' => 'date',
        'actif' => 'boolean',
        'sous_controle' => 'boolean',
    ];

    // =========================================================================
    // RELATIONS
    // =========================================================================

    /**
     * Relation inverse : cette maladie appartient à un profil médical.
     */
    public function profilMedical(): BelongsTo
    {
        return $this->belongsTo(ProfilMedical::class, 'profil_medical_id');
    }

    // =========================================================================
    // ACCESSEURS
    // =========================================================================

    /**
     * Retourne la durée depuis le diagnostic en années et mois.
     * Accessible via $maladie->anciennete
     */
    public function getAncienneteAttribute(): ?string
    {
        if (! $this->date_diagnostic) {
            return null;
        }

        $diff = $this->date_diagnostic->diff(now());

        if ($diff->y > 0) {
            return $diff->y.' an'.($diff->y > 1 ? 's' : '').
                   ($diff->m > 0 ? ' et '.$diff->m.' mois' : '');
        }

        return $diff->m.' mois';
    }

    // =========================================================================
    // SCOPES
    // =========================================================================

    /** Scope : uniquement les maladies actives */
    public function scopeActives($query)
    {
        return $query->where('actif', true);
    }

    /** Scope : uniquement les maladies sous contrôle */
    public function scopeSousControle($query)
    {
        return $query->where('sous_controle', true);
    }
}
