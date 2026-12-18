<?php

namespace App\Models;

use App\Enums\NiveauAlerte;
use App\Enums\SourceMesure;
use App\Enums\TypeParametreVital;
use App\Traits\HasUuid;
use Carbon\Carbon;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasOne;
use Illuminate\Database\Eloquent\SoftDeletes;

/**
 * ============================================================
 * Modèle ParametreVital
 * ============================================================
 *
 * Représente UNE mesure d'un paramètre vital enregistrée
 * à un instant précis pour un patient donné.
 *
 * Principes POO appliqués :
 *   - Encapsulation : attributs cachés / accesseurs / mutateurs
 *   - Héritage      : étend Model (Eloquent)
 *   - Composition   : Traits HasUuid, SoftDeletes
 *
 * Points de conception clés :
 *
 *   1. Deux colonnes de valeur (valeur_primaire + valeur_secondaire)
 *      La tension artérielle a deux composantes (systolique/diastolique).
 *      Tous les autres paramètres n'utilisent que valeur_primaire.
 *
 *   2. niveau_alerte calculé AUTOMATIQUEMENT par le moteur
 *      (MoteurAlerteService) lors de l'enregistrement.
 *      Il est stocké pour l'historique et les statistiques.
 *
 *   3. notes : champ libre permettant au patient d'annoter
 *      le contexte (ex: "après sport", "au réveil").
 *
 * @property string $id
 * @property string $patient_id
 * @property TypeParametreVital $type
 * @property float $valeur_primaire
 * @property float|null $valeur_secondaire (tension diastolique)
 * @property NiveauAlerte $niveau_alerte
 * @property SourceMesure $source
 * @property string|null $notes
 * @property Carbon $mesure_a Horodatage de la mesure réelle
 * @property Carbon $created_at
 *                              ============================================================
 */
class ParametreVital extends Model
{
    use HasFactory;
    use HasUuid;
    use SoftDeletes;

    protected $table = 'parametres_vitaux';

    /**
     * Attributs assignables en masse.
     * La clé patient_id est ici : elle est forcée par le contrôleur
     * depuis l'utilisateur authentifié, pas depuis la requête HTTP.
     */
    protected $fillable = [
        'patient_id',
        'type',
        'valeur_primaire',
        'valeur_secondaire',  // null sauf pour tension artérielle
        'unite',
        'niveau_alerte',
        'source',
        'notes',
        'mesure_a',
    ];

    /**
     * Conversions de types automatiques (casting Eloquent).
     */
    protected $casts = [
        'type' => TypeParametreVital::class,
        'niveau_alerte' => NiveauAlerte::class,
        'source' => SourceMesure::class,
        'valeur_primaire' => 'float',
        'valeur_secondaire' => 'float',
        'mesure_a' => 'datetime',
    ];

    // ─────────────────────────────────────────────────────────────────────
    // RELATIONS ELOQUENT
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Le patient propriétaire de cette mesure.
     */
    public function patient(): BelongsTo
    {
        return $this->belongsTo(Utilisateur::class, 'patient_id');
    }

    /**
     * L'alerte éventuellement générée par cette mesure.
     * Une mesure normale n'a pas d'alerte associée.
     */
    public function alerte(): HasOne
    {
        return $this->hasOne(Alerte::class, 'parametre_vital_id');
    }

    // ─────────────────────────────────────────────────────────────────────
    // ACCESSEURS (encapsulation des règles de présentation)
    // ─────────────────────────────────────────────────────────────────────

    /**
     * Retourne une représentation lisible de la valeur.
     *
     * Exemples :
     *   FrequenceCardiaque → "72 bpm"
     *   TensionArterielle  → "120/80 mmHg"
     *   Temperature        → "37.1 °C"
     */
    public function getValeurFormateeAttribute(): string
    {
        if ($this->type->estBiValeur() && $this->valeur_secondaire !== null) {
            return sprintf(
                '%g/%g %s',
                $this->valeur_primaire,
                $this->valeur_secondaire,
                $this->unite
            );
        }

        return sprintf('%g %s', $this->valeur_primaire, $this->unite);
    }

    /**
     * Indique si cette mesure a déclenché une alerte.
     */
    public function estEnAlerte(): bool
    {
        return $this->niveau_alerte !== NiveauAlerte::NORMAL;
    }
}
