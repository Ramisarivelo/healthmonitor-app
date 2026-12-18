<?php

namespace App\Models;

use App\Enums\NiveauAlerte;
use App\Enums\SourceMesure;
use App\Enums\TypeParametreVital;
use App\Traits\EnregistrableAudit;
use App\Traits\HasUuid;
use Carbon\Carbon;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasOne;
use Illuminate\Database\Eloquent\SoftDeletes;

/**
 * ============================================================
 * Modèle MesureVitale
 * ============================================================
 *
 * Représente une mesure unique d'un paramètre vital enregistrée
 * par un patient (manuellement ou via capteur connecté).
 *
 * C'est la table centrale du module Dashboard :
 * toutes les statistiques, graphiques et alertes en découlent.
 *
 * Chaque enregistrement est IMMUABLE après création :
 *  - On ne modifie jamais une mesure passée (intégrité médicale)
 *  - La suppression est logique (SoftDelete) pour l'audit
 *
 * @property string $id
 * @property string $patient_id UUID du patient
 * @property TypeParametreVital $type_parametre Type de mesure (enum)
 * @property float $valeur Valeur numérique mesurée
 * @property string $unite Unité (redondant pour historique fiable)
 * @property NiveauAlerte $niveau_alerte Calculé au moment de la saisie
 * @property SourceMesure $source Origine de la mesure
 * @property string|null $appareil_nom Nom de l'appareil source
 * @property string|null $appareil_id Identifiant de l'appareil (Bluetooth, etc.)
 * @property Carbon $mesure_a Horodatage RÉEL de la mesure
 * @property string|null $notes Commentaire libre du patient
 * @property bool $est_valide False si mesure invalidée par le médecin
 * @property array|null $metadata Données complémentaires JSON (contexte, etc.)
 * @property Carbon $created_at
 * @property Carbon|null $deleted_at
 */
class MesureVitale extends Model
{
    use EnregistrableAudit;
    use HasFactory;
    use HasUuid;
    use SoftDeletes;

    protected $table = 'mesures_vitales';

    /**
     * Pas de updated_at : une mesure est IMMUABLE une fois créée.
     * Modifier une mesure médicale serait une falsification de données.
     */
    public const UPDATED_AT = null;

    protected $fillable = [
        'patient_id',
        'type_parametre',
        'valeur',
        'unite',
        'niveau_alerte',
        'source',
        'appareil_nom',
        'appareil_id',
        'mesure_a',         // Horodatage de la mesure (peut différer de created_at)
        'notes',
        'est_valide',
        'metadata',         // JSON : données contextuelles (position, activité, etc.)
        'saisie_par_id',    // UUID si saisie par un médecin (différent du patient)
    ];

    protected $casts = [
        'type_parametre' => TypeParametreVital::class,
        'niveau_alerte' => NiveauAlerte::class,
        'source' => SourceMesure::class,
        'valeur' => 'float',
        'mesure_a' => 'datetime',
        'est_valide' => 'boolean',
        'metadata' => 'array',
    ];

    // =========================================================================
    // RELATIONS
    // =========================================================================

    /**
     * Le patient qui a fait la mesure.
     */
    public function patient(): BelongsTo
    {
        return $this->belongsTo(Utilisateur::class, 'patient_id');
    }

    /**
     * Le praticien qui a saisi la mesure (si différent du patient).
     * Nullable : null = saisie par le patient lui-même.
     */
    public function saisieParMedecin(): BelongsTo
    {
        return $this->belongsTo(Utilisateur::class, 'saisie_par_id');
    }

    /**
     * L'alerte générée par cette mesure (relation 1-1, si alerte déclenchée).
     */
    public function alerte(): HasOne
    {
        return $this->hasOne(Alerte::class, 'parametre_vital_id');
    }

    // =========================================================================
    // ACCESSEURS
    // =========================================================================

    /**
     * Retourne la valeur formatée avec son unité.
     * Ex : "72 bpm", "36.5 °C", "98 %"
     *
     * Accessible via $mesure->valeur_formatee
     */
    public function getValeurFormateeAttribute(): string
    {
        if ($this->type_parametre === TypeParametreVital::TENSION_ARTERIELLE && isset($this->metadata['valeur_secondaire'])) {
            return $this->valeur.'/'.$this->metadata['valeur_secondaire'].' '.$this->unite;
        }

        // Formatage selon le type : entier pour bpm, 1 décimale pour températures
        $precision = in_array($this->type_parametre, [
            TypeParametreVital::TEMPERATURE,
            TypeParametreVital::GLYCEMIE,
        ]) ? 1 : 0;

        return number_format($this->valeur, $precision).' '.$this->unite;
    }

    /**
     * Indique si cette mesure a déclenché une alerte urgente.
     * Accessible via $mesure->est_urgente
     */
    public function getEstUrgenteAttribute(): bool
    {
        return in_array($this->niveau_alerte, [
            NiveauAlerte::URGENT,
        ]);
    }

    /**
     * Retourne l'âge de la mesure en langage naturel.
     * Ex : "il y a 5 minutes", "hier à 14h30"
     *
     * Accessible via $mesure->il_y_a
     */
    public function getIlYAAttribute(): string
    {
        return $this->mesure_a->diffForHumans();
    }

    // =========================================================================
    // SCOPES (filtres Eloquent réutilisables)
    // =========================================================================

    /**
     * Scope : mesures d'un type spécifique.
     * Usage : MesureVitale::ofType(TypeParametreVital::FREQUENCE_CARDIAQUE)
     */
    public function scopeOfType($query, TypeParametreVital $type)
    {
        return $query->where('type_parametre', $type->value);
    }

    /**
     * Scope : mesures valides uniquement (non invalidées par un médecin).
     */
    public function scopeValides($query)
    {
        return $query->where('est_valide', true);
    }

    /**
     * Scope : mesures urgentes ou critiques (pour le tableau de bord d'alertes).
     */
    public function scopeAlertantes($query)
    {
        return $query->whereIn('niveau_alerte', [
            NiveauAlerte::URGENT->value,
        ]);
    }

    /**
     * Scope : mesures des N derniers jours.
     * Usage : ->derniersJours(7)
     */
    public function scopeDerniersJours($query, int $jours = 7)
    {
        return $query->where('mesure_a', '>=', now()->subDays($jours));
    }

    /**
     * Scope : mesures dans une plage de dates.
     */
    public function scopeEntreDates($query, string $debut, string $fin)
    {
        return $query->whereBetween('mesure_a', [$debut, $fin]);
    }

    /**
     * Scope : dernière mesure de chaque type (utile pour l'état actuel).
     */
    public function scopeDerniereParType($query)
    {
        return $query->whereIn('id', function ($sub) {
            $sub->selectRaw('MAX(id)')
                ->from('mesures_vitales')
                ->whereNull('deleted_at')
                ->groupBy('type_parametre', 'patient_id');
        });
    }

    /**
     * Scope : ordonné par date de mesure décroissante (plus récent en premier).
     */
    public function scopeRecentsEnPremier($query)
    {
        return $query->orderBy('mesure_a', 'desc');
    }
}
