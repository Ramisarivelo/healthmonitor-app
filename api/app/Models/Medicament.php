<?php

namespace App\Models;

use App\Enums\FrequenceMedicament;
use App\Traits\EnregistrableAudit;
use App\Traits\HasUuid;
use Carbon\Carbon;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\SoftDeletes;

/**
 * Modèle Medicament
 *
 * Représente un médicament prescrit ou pris par le patient.
 * Chaque médicament est suivi individuellement pour :
 * - Générer des rappels de prise dans l'app Flutter
 * - Détecter les interactions médicamenteuses (future fonctionnalité)
 * - Permettre au médecin d'ajuster les prescriptions
 * - Tracer l'historique complet des traitements
 *
 * @property string $id
 * @property string $profil_medical_id
 * @property string $nom Nom commercial ou DCI (ex: "Doliprane", "Paracétamol")
 * @property string $dosage Dosage unitaire (ex: "500mg", "1000mg")
 * @property FrequenceMedicament $frequence Fréquence de prise
 * @property string|null $horaires_prise JSON : ["08:00", "12:00", "20:00"]
 * @property string|null $voie_administration oral, injectable, cutané, inhalé...
 * @property Carbon|null $date_debut Début du traitement
 * @property Carbon|null $date_fin Fin prévue (null = traitement indéfini)
 * @property bool $actif True si traitement en cours
 * @property string|null $prescripteur Nom du médecin prescripteur
 * @property string|null $indication Pour quelle condition (ex: "Hypertension")
 * @property string|null $effets_secondaires Effets secondaires observés
 * @property string|null $notes
 */
class Medicament extends Model
{
    use EnregistrableAudit;
    use HasFactory;
    use HasUuid;
    use SoftDeletes;

    protected $table = 'medicaments';

    protected $fillable = [
        'profil_medical_id',
        'nom',
        'dosage',
        'frequence',
        'horaires_prise',       // JSON : tableau d'heures de prise ["08:00", "20:00"]
        'voie_administration',  // oral | injectable | cutane | inhale | sublingual | autre
        'date_debut',
        'date_fin',
        'actif',
        'prescripteur',
        'indication',           // Maladie ou symptôme traité
        'effets_secondaires',   // Effets indésirables observés par le patient
        'notes',
        'code_atc',             // Code ATC (Anatomical Therapeutic Chemical) international
        'est_sans_ordonnance',  // OTC (Over The Counter) = sans ordonnance
    ];

    protected $casts = [
        'frequence' => FrequenceMedicament::class,
        'horaires_prise' => 'array',   // JSON → array PHP automatiquement
        'date_debut' => 'date',
        'date_fin' => 'date',
        'actif' => 'boolean',
        'est_sans_ordonnance' => 'boolean',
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
     * Vérifie si le traitement est expiré (date_fin dépassée).
     * Accessible via $medicament->est_expire
     */
    public function getEstExpireAttribute(): bool
    {
        return ! is_null($this->date_fin) && $this->date_fin->isPast();
    }

    /**
     * Retourne le nombre de jours restants de traitement.
     * Retourne null si le traitement est indéfini (date_fin = null).
     * Accessible via $medicament->jours_restants
     */
    public function getJoursRestantsAttribute(): ?int
    {
        if (! $this->date_fin) {
            return null; // Traitement à durée indéterminée
        }

        if ($this->date_fin->isPast()) {
            return 0;
        }

        return now()->diffInDays($this->date_fin);
    }

    /**
     * Retourne la durée totale du traitement en jours.
     * Accessible via $medicament->duree_traitement_jours
     */
    public function getDurееTraitementJoursAttribute(): ?int
    {
        if (! $this->date_debut || ! $this->date_fin) {
            return null;
        }

        return $this->date_debut->diffInDays($this->date_fin);
    }

    // =========================================================================
    // SCOPES
    // =========================================================================

    /** Scope : uniquement les médicaments en cours */
    public function scopeActifs($query)
    {
        return $query->where('actif', true);
    }

    /** Scope : médicaments arrivant bientôt à expiration (dans les 7 jours) */
    public function scopeExpirantBientot($query, int $joursAvance = 7)
    {
        return $query->where('actif', true)
            ->whereNotNull('date_fin')
            ->whereBetween('date_fin', [now(), now()->addDays($joursAvance)]);
    }
}
