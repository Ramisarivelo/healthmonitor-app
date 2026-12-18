<?php

namespace App\Models;

use App\Enums\ActionJournal;
use App\Traits\HasUuid;
use Carbon\Carbon;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/**
 * ====================================================================
 * Modèle JournalSysteme
 * ====================================================================
 *
 * Journal système enrichi dédié à l'administration.
 * Complète le JournalAudit (qui trace les CRUD Eloquent) en
 * journalisant les événements applicatifs métier (connexions,
 * tentatives d'intrusion, changements de configuration, etc.).
 *
 * Différence avec JournalAudit :
 *   - JournalAudit  → déclenché automatiquement par le trait
 *                     EnregistrableAudit sur les modèles Eloquent
 *   - JournalSysteme → déclenché manuellement par les Services
 *                      pour les événements métier non liés à un CRUD
 *
 * @property string $id
 * @property string|null $utilisateur_id Acteur de l'action
 * @property string $action Valeur de ActionJournal
 * @property string $categorie auth | utilisateur | medical | systeme | securite
 * @property string $severite info | warning | danger
 * @property string|null $message Description lisible
 * @property array|null $contexte Données JSON complémentaires
 * @property string|null $adresse_ip IP de l'acteur
 * @property string|null $agent_utilisateur User-Agent du client
 * @property string|null $route Route Laravel appelée
 * @property string|null $methode_http GET | POST | PUT | DELETE…
 * @property int|null $code_reponse Code HTTP de la réponse
 * @property int|null $duree_ms Temps d'exécution en millisecondes
 * @property Carbon $cree_a
 */
class JournalSysteme extends Model
{
    use HasUuid;

    // ✅ CORRECTION BUG-BE-01 : table correcte
    protected $table = 'journal_systeme';

    /**
     * ✅ CORRECTION BUG-BE-20 : Déclaration des timestamps
     * Le journal ne se modifie jamais — immuabilité totale.
     */
    public const UPDATED_AT = null;

    public const CREATED_AT = 'cree_a';

    protected $fillable = [
        'utilisateur_id',
        'action',
        'categorie',
        'severite',
        'message',
        'contexte',
        'adresse_ip',
        'agent_utilisateur',
        'route',
        'methode_http',
        'code_reponse',
        'duree_ms',
        'cree_a',
    ];

    protected $casts = [
        'contexte' => 'array',    // Décodage JSON automatique
        'cree_a' => 'datetime',
        'duree_ms' => 'integer',
    ];

    // ──────────────────────────────────────────────────────────────────
    // RELATIONS
    // ──────────────────────────────────────────────────────────────────

    /**
     * L'utilisateur qui a déclenché l'action (null = action système).
     */
    public function utilisateur(): BelongsTo
    {
        return $this->belongsTo(Utilisateur::class, 'utilisateur_id');
    }

    // ──────────────────────────────────────────────────────────────────
    // SCOPES — Filtres réutilisables
    // ──────────────────────────────────────────────────────────────────

    /**
     * Filtre les logs d'une catégorie donnée.
     */
    public function scopeCategorie(Builder $query, string $categorie): Builder
    {
        return $query->where('categorie', $categorie);
    }

    /**
     * Filtre les logs d'une sévérité donnée.
     */
    public function scopeSeverite(Builder $query, string $severite): Builder
    {
        return $query->where('severite', $severite);
    }

    /**
     * Filtre les logs liés à un utilisateur spécifique.
     */
    public function scopePourUtilisateur(Builder $query, string $utilisateurId): Builder
    {
        return $query->where('utilisateur_id', $utilisateurId);
    }

    /**
     * Filtre les logs dans une plage de dates.
     */
    public function scopeDansPeriode(Builder $query, string $debut, string $fin): Builder
    {
        return $query->whereBetween('cree_a', [$debut, $fin]);
    }

    /**
     * Filtre les logs depuis une IP donnée.
     */
    public function scopeDepuisIp(Builder $query, string $ip): Builder
    {
        return $query->where('adresse_ip', $ip);
    }
}
