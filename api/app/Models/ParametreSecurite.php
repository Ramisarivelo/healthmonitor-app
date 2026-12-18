<?php

namespace App\Models;

use App\Traits\HasUuid;
use Illuminate\Database\Eloquent\Model;

/**
 * ====================================================================
 * Modèle ParametreSecurite
 * ====================================================================
 *
 * Stocke la politique de sécurité configurable du système.
 * Un seul enregistrement actif (pattern Singleton).
 *
 * Couvre :
 *   - Politique de mots de passe (longueur, complexité, expiration)
 *   - Politique de sessions (durée, sessions simultanées)
 *   - Rate limiting (seuils par endpoint, par IP)
 *   - Liste des IPs bloquées (blacklist)
 *   - Liste des IPs autorisées (whitelist admin)
 *   - Politique de verrouillage de compte
 *   - Configuration 2FA
 *
 * @property string $id
 * @property int $mdp_longueur_min Longueur minimale du MDP
 * @property bool $mdp_majuscule_requis Majuscule obligatoire
 * @property bool $mdp_chiffre_requis Chiffre obligatoire
 * @property bool $mdp_symbole_requis Symbole spécial obligatoire
 * @property int $mdp_expiration_jours Expiration du MDP (0 = jamais)
 * @property int $session_duree_minutes Durée de vie d'un token
 * @property int $session_max_simultanees Sessions simultanées max
 * @property int $verrouillage_tentatives Tentatives avant blocage
 * @property int $verrouillage_duree_min Durée du blocage en minutes
 * @property int $rate_limit_requetes Requêtes par minute par IP
 * @property int $rate_limit_auth_tentatives Tentatives auth par minute
 * @property array $ips_bloquees IPs blacklistées
 * @property array $ips_autorisees_admin IPs whitelist admin
 * @property bool $double_auth_obligatoire 2FA obligatoire pour médecins/admins
 * @property bool $actif
 *                       ====================================================================
 */
class ParametreSecurite extends Model
{
    use HasUuid;

    protected $table = 'parametres_securite';

    protected $fillable = [
        'mdp_longueur_min',
        'mdp_majuscule_requis',
        'mdp_chiffre_requis',
        'mdp_symbole_requis',
        'mdp_expiration_jours',
        'session_duree_minutes',
        'session_max_simultanees',
        'verrouillage_tentatives',
        'verrouillage_duree_min',
        'rate_limit_requetes',
        'rate_limit_auth_tentatives',
        'ips_bloquees',
        'ips_autorisees_admin',
        'double_auth_obligatoire',
        'actif',
    ];

    protected $casts = [
        'mdp_majuscule_requis' => 'boolean',
        'mdp_chiffre_requis' => 'boolean',
        'mdp_symbole_requis' => 'boolean',
        'double_auth_obligatoire' => 'boolean',
        'actif' => 'boolean',
        'ips_bloquees' => 'array',
        'ips_autorisees_admin' => 'array',
        'mdp_longueur_min' => 'integer',
        'mdp_expiration_jours' => 'integer',
        'session_duree_minutes' => 'integer',
        'session_max_simultanees' => 'integer',
        'verrouillage_tentatives' => 'integer',
        'verrouillage_duree_min' => 'integer',
        'rate_limit_requetes' => 'integer',
        'rate_limit_auth_tentatives' => 'integer',
    ];

    // ──────────────────────────────────────────────────────────────────
    // PATTERN SINGLETON
    // ──────────────────────────────────────────────────────────────────

    /**
     * Retourne la configuration de sécurité active.
     */
    public static function courante(): self
    {
        return static::where('actif', true)->first()
            ?? static::creerParDefaut();
    }

    /**
     * Crée la politique de sécurité par défaut conforme RGPD/sécurité médicale.
     */
    private static function creerParDefaut(): self
    {
        return static::create([
            'mdp_longueur_min' => 8,
            'mdp_majuscule_requis' => true,
            'mdp_chiffre_requis' => true,
            'mdp_symbole_requis' => true,
            'mdp_expiration_jours' => 90,    // RGPD recommande 90 jours
            'session_duree_minutes' => 60,    // 1 heure de session
            'session_max_simultanees' => 3,     // 3 appareils max
            'verrouillage_tentatives' => 5,     // Blocage après 5 échecs
            'verrouillage_duree_min' => 15,    // Blocage 15 minutes
            'rate_limit_requetes' => 60,    // 60 req/min par IP
            'rate_limit_auth_tentatives' => 5,     // 5 tentatives auth/min
            'ips_bloquees' => [],
            'ips_autorisees_admin' => [],    // Vide = toutes IPs autorisées
            'double_auth_obligatoire' => false,
            'actif' => true,
        ]);
    }

    /**
     * Vérifie si une IP est dans la liste noire.
     */
    public function ipEstBloquee(string $ip): bool
    {
        return in_array($ip, $this->ips_bloquees ?? []);
    }

    /**
     * Vérifie si une IP est dans la liste blanche admin.
     * Si la whitelist est vide, toutes les IPs sont autorisées.
     */
    public function ipEstAutoriseeAdmin(string $ip): bool
    {
        $whitelist = $this->ips_autorisees_admin ?? [];

        return empty($whitelist) || in_array($ip, $whitelist);
    }
}
