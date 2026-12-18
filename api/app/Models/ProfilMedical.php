<?php

namespace App\Models;

use App\Enums\GroupeSanguin;
use App\Enums\SexeBiologique;
use App\Traits\EnregistrableAudit;
use App\Traits\HasUuid;
use Carbon\Carbon;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

/**
 * Modèle ProfilMedical
 *
 * Entité centrale du module de profil médical.
 * Contient les données médicales de base d'un patient.
 *
 * @property string $id
 * @property string $utilisateur_id
 * @property GroupeSanguin|null $groupe_sanguin
 * @property SexeBiologique|null $sexe
 * @property int|null $age
 * @property float|null $poids_kg
 * @property float|null $taille_cm
 * @property string|null $notes_medicales
 * @property string|null $medecin_traitant_id
 * @property bool $profil_complet
 * @property Carbon $created_at
 * @property Carbon $updated_at
 * @property Carbon|null $deleted_at
 */
class ProfilMedical extends Model
{
    use EnregistrableAudit;
    use HasFactory;
    use HasUuid;
    use SoftDeletes;

    protected $table = 'profils_medicaux';

    protected $fillable = [
        'utilisateur_id',
        'groupe_sanguin',
        'sexe',
        'age',
        'poids_kg',
        'taille_cm',
        'notes_medicales',
        'medecin_traitant_id',
        'date_naissance',
        'lieu_naissance',
        'profession',
        'situation_familiale',
        'contact_urgence_nom',
        'contact_urgence_tel',
        'contact_urgence_lien',
        'assurance_maladie_num',
        'medecin_traitant_nom',
        'profil_complet',
    ];

    protected $hidden = [
        'assurance_maladie_num',
    ];

    protected $casts = [
        'groupe_sanguin' => GroupeSanguin::class,
        'sexe' => SexeBiologique::class,
        'poids_kg' => 'float',
        'taille_cm' => 'float',
        'age' => 'integer',
        'date_naissance' => 'date',
        'profil_complet' => 'boolean',
    ];

    // =========================================================================
    // RELATIONS ELOQUENT
    // =========================================================================

    public function utilisateur(): BelongsTo
    {
        return $this->belongsTo(Utilisateur::class, 'utilisateur_id');
    }

    /**
     * ✅ CORRECTION BUG-API-05 : Relation vers le médecin traitant (si utilisateur du système).
     */
    public function medecinTraitant(): BelongsTo
    {
        return $this->belongsTo(Utilisateur::class, 'medecin_traitant_id');
    }

    public function maladiesChroniques(): HasMany
    {
        return $this->hasMany(MaladieChronique::class, 'profil_medical_id')
            ->orderBy('date_diagnostic', 'desc');
    }

    public function medicaments(): HasMany
    {
        return $this->hasMany(Medicament::class, 'profil_medical_id');
    }

    public function medicamentsActifs(): HasMany
    {
        return $this->hasMany(Medicament::class, 'profil_medical_id')
            ->where('actif', true)
            ->orderBy('nom');
    }

    public function allergies(): HasMany
    {
        return $this->hasMany(Allergie::class, 'profil_medical_id');
    }

    public function allergiesSeveres(): HasMany
    {
        return $this->hasMany(Allergie::class, 'profil_medical_id')
            ->where('gravite', 'severe');
    }

    // =========================================================================
    // ACCESSEURS (Getters calculés)
    // =========================================================================

    public function getImcAttribute(): ?float
    {
        if (! $this->poids_kg || ! $this->taille_cm || $this->taille_cm == 0) {
            return null;
        }

        $tailleEnMetres = $this->taille_cm / 100;

        return round($this->poids_kg / ($tailleEnMetres ** 2), 2);
    }

    public function getCategorieImcAttribute(): ?array
    {
        $imc = $this->imc;

        if ($imc === null) {
            return null;
        }

        return match (true) {
            $imc < 16.0 => ['code' => 'maigreur_severe',   'libelle' => 'Maigreur sévère',      'couleur' => 'red'],
            $imc < 17.0 => ['code' => 'maigreur_moderee',  'libelle' => 'Maigreur modérée',     'couleur' => 'orange'],
            $imc < 18.5 => ['code' => 'maigreur_legere',   'libelle' => 'Maigreur légère',      'couleur' => 'yellow'],
            $imc < 25.0 => ['code' => 'normal',            'libelle' => 'Poids normal',         'couleur' => 'green'],
            $imc < 30.0 => ['code' => 'surpoids',          'libelle' => 'Surpoids',             'couleur' => 'yellow'],
            $imc < 35.0 => ['code' => 'obesite_1',         'libelle' => 'Obésité modérée',      'couleur' => 'orange'],
            $imc < 40.0 => ['code' => 'obesite_2',         'libelle' => 'Obésité sévère',       'couleur' => 'red'],
            default => ['code' => 'obesite_3',         'libelle' => 'Obésité morbide',      'couleur' => 'red'],
        };
    }

    public function getAgeCalculeAttribute(): ?int
    {
        if ($this->date_naissance) {
            return $this->date_naissance->age;
        }

        return $this->age;
    }

    public function getEstCompletPourMonitoringAttribute(): bool
    {
        return ! is_null($this->sexe)
            && (! is_null($this->age) || ! is_null($this->date_naissance))
            && ! is_null($this->poids_kg)
            && ! is_null($this->taille_cm);
    }

    public function getResumeMedicalAttribute(): array
    {
        return [
            'groupe_sanguin' => $this->groupe_sanguin?->value,
            'imc' => $this->imc,
            'categorie_imc' => $this->categorie_imc,
            'nb_maladies_chroniques' => $this->maladiesChroniques()->count(),
            'nb_medicaments_actifs' => $this->medicamentsActifs()->count(),
            'nb_allergies' => $this->allergies()->count(),
            'allergies_severes' => $this->allergiesSeveres()->pluck('substance')->toArray(),
            'profil_complet' => $this->est_complet_pour_monitoring,
        ];
    }

    // =========================================================================
    // SCOPES
    // =========================================================================

    public function scopeAvecAllergiesSeveres($query)
    {
        return $query->whereHas('allergies', function ($q) {
            $q->where('gravite', 'severe');
        });
    }

    public function scopeIncomplets($query)
    {
        return $query->where(function ($q) {
            $q->whereNull('sexe')
                ->orWhereNull('poids_kg')
                ->orWhereNull('taille_cm')
                ->orWhere(function ($q2) {
                    $q2->whereNull('age')->whereNull('date_naissance');
                });
        });
    }

    public function scopeGroupeSanguin($query, string $groupe)
    {
        return $query->where('groupe_sanguin', $groupe);
    }
}
