<?php

namespace App\Models;

use App\Traits\HasUuid;
use Carbon\Carbon;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/**
 * ====================================================================
 * Modèle RequeteApi
 * ====================================================================
 *
 * Enregistre chaque requête HTTP reçue par l'API HealthMonitor.
 * Alimenté par le Middleware MiddlewareSurveillanceApi.
 *
 * Utilisations :
 *   - Monitoring des performances (temps de réponse, endpoints lents)
 *   - Détection d'anomalies (pics de trafic, erreurs répétées)
 *   - Comptage du rate limiting par IP/utilisateur
 *   - Statistiques d'usage par endpoint
 *   - Débogage post-incident (replay de requêtes)
 *
 * Volume important → table partitionnée par jour recommandée.
 * La commande PurgerAnciensLogs nettoie les données anciennes.
 *
 * @property string $id
 * @property string|null $utilisateur_id Null si non authentifié
 * @property string $methode_http GET | POST | PUT | PATCH | DELETE
 * @property string $url URL complète appelée
 * @property string $route_nom Nom Laravel de la route
 * @property int $code_statut Code HTTP de la réponse
 * @property int $duree_ms Durée de traitement en ms
 * @property int $taille_reponse Taille de la réponse en octets
 * @property string|null $adresse_ip IP du client
 * @property string|null $agent_utilisateur User-Agent
 * @property array|null $parametres Paramètres de la requête (filtrés)
 * @property bool $est_erreur True si code >= 400
 * @property string|null $message_erreur Message d'erreur si applicable
 * @property Carbon $cree_a
 *                          ====================================================================
 */
class RequeteApi extends Model
{
    use HasUuid;

    protected $table = 'requetes_api';

    public const UPDATED_AT = null; // Immuable

    protected $fillable = [
        'utilisateur_id',
        'methode_http',
        'url',
        'route_nom',
        'code_statut',
        'duree_ms',
        'taille_reponse',
        'adresse_ip',
        'agent_utilisateur',
        'parametres',
        'est_erreur',
        'message_erreur',
        'cree_a',
    ];

    protected $casts = [
        'parametres' => 'array',
        'est_erreur' => 'boolean',
        'duree_ms' => 'integer',
        'taille_reponse' => 'integer',
        'cree_a' => 'datetime',
    ];

    // ──────────────────────────────────────────────────────────────────
    // RELATIONS
    // ──────────────────────────────────────────────────────────────────

    public function utilisateur(): BelongsTo
    {
        return $this->belongsTo(Utilisateur::class, 'utilisateur_id');
    }

    // ──────────────────────────────────────────────────────────────────
    // SCOPES
    // ──────────────────────────────────────────────────────────────────

    /** Filtre uniquement les requêtes en erreur (4xx et 5xx). */
    public function scopeErreurs(Builder $query): Builder
    {
        return $query->where('est_erreur', true);
    }

    /** Filtre les requêtes lentes (duree_ms > seuil). */
    public function scopeLentes(Builder $query, int $seuilMs = 1000): Builder
    {
        return $query->where('duree_ms', '>', $seuilMs);
    }

    /** Filtre les requêtes d'une IP spécifique. */
    public function scopeDepuisIp(Builder $query, string $ip): Builder
    {
        return $query->where('adresse_ip', $ip);
    }

    /** Filtre par route. */
    public function scopePourRoute(Builder $query, string $routeNom): Builder
    {
        return $query->where('route_nom', $routeNom);
    }

    /** Filtre les requêtes sur une fenêtre de temps. */
    public function scopeDerniereMinutes(Builder $query, int $minutes): Builder
    {
        return $query->where('cree_a', '>=', now()->subMinutes($minutes));
    }
}
