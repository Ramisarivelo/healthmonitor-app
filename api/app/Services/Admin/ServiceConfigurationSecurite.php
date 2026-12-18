<?php

// ============================================================
// CHEMIN : api/app/Services/Admin/ServiceConfigurationSecurite.php
//
// VERSION UNIFIÉE — Fusion des deux versions avec corrections :
//
// BUG-NS-01 [CRITIQUE] — namespace App\Services déclaré mais controller
//   l'importe sous App\Services\Admin → "Target class does not exist"
//   FIX : namespace changé en App\Services\Admin ✅
//
// BUG-NS-02 [IMPORTANT] — Incohérence des noms de colonnes entre versions
//   V1 utilise : verrouillage_tentatives, verrouillage_duree_min, ips_bloquees, ips_autorisees_admin
//   V2 utilise : tentatives_max, duree_blocage_minutes, ip_blacklist, ip_whitelist_admin
//   FIX : Aligner sur les noms réels de la table parametres_securite (dump SQL) ✅
//
// BUG-NS-03 [AMÉLIORATION] — Journalisation avec ActionJournal cohérent
//   FIX : Utiliser les bons enums ActionJournal ✅
//
// BUG-NS-04 [AMÉLIORATION] — Gestion de la whitelist admin avec sécurité
//   FIX : Ajouter vérification pour éviter de s'isoler soi-même ✅
// ============================================================

namespace App\Services\Admin; // ✅ CORRECTION BUG-NS-01

use App\Enums\ActionJournal;
use App\Models\JournalSysteme;
use App\Models\ParametreSecurite;
use App\Models\Utilisateur;

/**
 * ServiceConfigurationSecurite
 *
 * Gère intégralement la politique de sécurité du système HealthMonitor.
 *
 * Fonctionnalités :
 *   A. Consultation et mise à jour de la politique (MDP, sessions…)
 *   B. Gestion de la blacklist IP (bloquer / débloquer)
 *   C. Gestion de la whitelist admin IP
 *   D. Verrouillage de compte après tentatives échouées
 *   E. Détection et réponse aux tentatives d'intrusion
 *   F. Rapports de sécurité (tentatives, IPs suspectes)
 *
 * Toutes les modifications de configuration sont journalisées
 * dans le JournalSysteme avec l'identité de l'admin.
 *
 * Principe SOLID — SRP :
 *   Ce service ne gère QUE la sécurité système.
 *   L'authentification métier est dans AuthenticationService.
 */
class ServiceConfigurationSecurite
{
    public function __construct(
        private readonly ServiceJournalisation $journalisation
    ) {}

    // ──────────────────────────────────────────────────────────────────
    // A. CONSULTATION ET MISE À JOUR DE LA POLITIQUE
    // ──────────────────────────────────────────────────────────────────

    /**
     * Retourne la politique de sécurité active (sans données sensibles).
     */
    public function obtenirPolitique(): array
    {
        $config = $this->getConfig();

        return [
            'id' => $config->id ?? null,

            // Politique de mots de passe
            'politique_mdp' => [
                'longueur_min' => $config->mdp_longueur_min ?? 8,
                'majuscule_requis' => (bool) ($config->mdp_majuscule_requis ?? true),
                'chiffre_requis' => (bool) ($config->mdp_chiffre_requis ?? true),
                'symbole_requis' => (bool) ($config->mdp_symbole_requis ?? false),
                'expiration_jours' => $config->mdp_expiration_jours ?? 90,
            ],

            // Politique de sessions
            'politique_session' => [
                'duree_minutes' => $config->session_duree_minutes ?? 480,
                'max_simultanees' => $config->session_max_simultanees ?? 3,
            ],

            // Verrouillage de compte (anti-bruteforce)
            'verrouillage_compte' => [
                'nb_tentatives' => $config->verrouillage_tentatives ?? 5,
                'duree_min' => $config->verrouillage_duree_min ?? 30,
            ],

            // Rate limiting
            'rate_limiting' => [
                'requetes_par_minute' => $config->rate_limit_requetes ?? 60,
                'auth_tentatives_par_minute' => $config->rate_limit_auth_tentatives ?? 10,
            ],

            // IPs
            'ips_bloquees' => $config->ips_bloquees ?? [],
            'ips_autorisees_admin' => $config->ips_autorisees_admin ?? [],
            'nb_ips_bloquees' => count($config->ips_bloquees ?? []),
            'nb_ips_whitelist_admin' => count($config->ips_autorisees_admin ?? []),

            // Double authentification
            'double_auth_obligatoire' => (bool) ($config->double_auth_obligatoire ?? false),

            // Métadonnées
            'mis_a_jour_le' => $config->updated_at?->toIso8601String(),
        ];
    }

    /**
     * Met à jour la politique de sécurité globale.
     *
     * @param  array  $donnees  Données validées par RequeteConfigurationSecurite
     * @param  Utilisateur  $admin  L'administrateur effectuant la modification
     * @return array La politique mise à jour
     */
    public function mettreAJourPolitique(array $donnees, Utilisateur $admin): array
    {
        $config = $this->getConfig();

        // ✅ BUG-NS-02 FIX : Aligner sur les noms de colonnes réels
        $champsAutorises = [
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
            'double_auth_obligatoire',
        ];

        // Filtrer les données reçues
        $champsModifies = array_intersect_key($donnees, array_flip($champsAutorises));

        // Convertir les booléens
        foreach (['mdp_majuscule_requis', 'mdp_chiffre_requis', 'mdp_symbole_requis', 'double_auth_obligatoire'] as $boolField) {
            if (array_key_exists($boolField, $champsModifies)) {
                $champsModifies[$boolField] = (bool) $champsModifies[$boolField];
            }
        }

        $config->update($champsModifies);

        // ✅ BUG-NS-03 FIX : Journalisation avec ActionJournal cohérent
        $this->journalisation->journaliser(
            ActionJournal::CONFIG_SECURITE_MODIF,
            $admin->id,
            "Politique de sécurité mise à jour par {$admin->email}",
            [
                'champs_modifies' => array_keys($champsModifies),
            ]
        );

        return $this->obtenirPolitique();
    }

    // ──────────────────────────────────────────────────────────────────
    // B. GESTION DE LA BLACKLIST IP
    // ──────────────────────────────────────────────────────────────────

    /**
     * Bloque une adresse IP (l'ajoute à la blacklist).
     * L'IP sera refusée immédiatement par MiddlewareSurveillanceApi.
     *
     * @param  string  $ip  Adresse IPv4 ou IPv6 à bloquer
     * @param  string|null  $raison  Motif du blocage
     * @return array La liste des IPs bloquées mise à jour
     *
     * @throws \InvalidArgumentException Si l'IP est invalide
     */
    public function bloquerIp(string $ip, ?string $raison, Utilisateur $admin): array
    {
        // Validation du format IP
        if (! filter_var($ip, FILTER_VALIDATE_IP)) {
            throw new \InvalidArgumentException("L'adresse IP '{$ip}' n'est pas valide.");
        }

        $config = $this->getConfig();
        $ipsBloquees = $config->ips_bloquees ?? [];

        // Éviter les doublons
        $ipEntry = ['ip' => $ip, 'raison' => $raison, 'ajoute_le' => now()->toIso8601String()];
        if (! in_array($ip, array_column($ipsBloquees, 'ip'))) {
            $ipsBloquees[] = $ipEntry;
            $config->update(['ips_bloquees' => $ipsBloquees]);
        }

        // ✅ BUG-NS-03 FIX : Journalisation cohérente
        $this->journalisation->journaliser(
            ActionJournal::IP_BLOQUEE,
            $admin->id,
            "IP {$ip} bloquée par {$admin->email}".($raison ? " — Raison : {$raison}" : ''),
            ['ip' => $ip, 'raison' => $raison]
        );

        return $ipsBloquees;
    }

    /**
     * Débloque une adresse IP (la retire de la blacklist).
     *
     * @return array La liste mise à jour
     */
    public function debloquerIp(string $ip, Utilisateur $admin): array
    {
        $config = $this->getConfig();
        $ipsBloquees = array_values(
            array_filter($config->ips_bloquees ?? [], fn ($entry) => $entry['ip'] !== $ip)
        );

        $config->update(['ips_bloquees' => $ipsBloquees]);

        // ✅ BUG-NS-03 FIX : Journalisation cohérente
        $this->journalisation->journaliser(
            ActionJournal::IP_DEBLOQUEE,
            $admin->id,
            "IP {$ip} débloquée par {$admin->email}",
            ['ip' => $ip]
        );

        return $ipsBloquees;
    }

    // ──────────────────────────────────────────────────────────────────
    // C. GESTION DE LA WHITELIST ADMIN
    // ──────────────────────────────────────────────────────────────────

    /**
     * Ajoute une IP à la whitelist des administrateurs.
     * Si la whitelist est activée, seules ces IPs peuvent accéder au panel admin.
     *
     *
     * @throws \InvalidArgumentException
     */
    public function ajouterIpWhitelistAdmin(string $ip, Utilisateur $admin): array
    {
        if (! filter_var($ip, FILTER_VALIDATE_IP)) {
            throw new \InvalidArgumentException("L'adresse IP '{$ip}' n'est pas valide.");
        }

        $config = $this->getConfig();
        $whitelist = $config->ips_autorisees_admin ?? [];

        if (! in_array($ip, $whitelist)) {
            $whitelist[] = $ip;
            $config->update(['ips_autorisees_admin' => $whitelist]);
        }

        // ✅ BUG-NS-03 FIX : Journalisation cohérente
        $this->journalisation->journaliser(
            ActionJournal::CONFIG_SECURITE_MODIF,
            $admin->id,
            "IP {$ip} ajoutée à la whitelist admin par {$admin->email}",
            ['ip' => $ip, 'action_detail' => 'ajout_whitelist_admin']
        );

        return $whitelist;
    }

    /**
     * Retire une IP de la whitelist admin.
     * ✅ BUG-NS-04 FIX : Sécurité pour éviter de s'isoler soi-même
     *
     *
     * @throws \InvalidArgumentException Si retirer cette IP isolerait l'admin
     */
    public function retirerIpWhitelistAdmin(string $ip, Utilisateur $admin): array
    {
        // ✅ BUG-NS-04 FIX : Vérifier que l'admin ne se retire pas lui-même
        $adminIp = $admin->derniere_ip ?? request()->ip();
        if ($ip === $adminIp) {
            throw new \InvalidArgumentException('Vous ne pouvez pas retirer votre propre IP de la whitelist.');
        }

        $config = $this->getConfig();
        $whitelist = array_values(
            array_filter($config->ips_autorisees_admin ?? [], fn ($existante) => $existante !== $ip)
        );

        $config->update(['ips_autorisees_admin' => $whitelist]);

        // ✅ BUG-NS-03 FIX : Journalisation cohérente
        $this->journalisation->journaliser(
            ActionJournal::CONFIG_SECURITE_MODIF,
            $admin->id,
            "IP {$ip} retirée de la whitelist admin par {$admin->email}",
            [
                'ip' => $ip,
                'whitelist_restante' => count($whitelist),
            ]
        );

        return $whitelist;
    }

    // ──────────────────────────────────────────────────────────────────
    // D. VERROUILLAGE DE COMPTE
    // ──────────────────────────────────────────────────────────────────

    /**
     * Vérifie si un compte doit être verrouillé suite à des échecs.
     * Appelée par AuthenticationService après chaque échec de connexion.
     *
     * @param  string  $email  Email du compte tentant la connexion
     * @return bool True si le compte doit être verrouillé
     */
    public function evaluerVerrouillageCompte(string $email): bool
    {
        $config = $this->getConfig();
        $fenetreMinutes = $config->verrouillage_duree_min ?? 30;

        // Compte le nombre d'échecs récents pour cet email
        $nbEchecs = JournalSysteme::where('action', ActionJournal::CONNEXION_ECHEC->value)
            ->where('created_at', '>=', now()->subMinutes($fenetreMinutes))
            ->whereRaw("donnees->>'email' = ?", [$email])
            ->count();

        return $nbEchecs >= ($config->verrouillage_tentatives ?? 5);
    }

    /**
     * Vérifie si une IP est bloquée
     */
    public function ipEstBloquee(string $ip): bool
    {
        $config = $this->getConfig();
        $ipsBloquees = $config->ips_bloquees ?? [];

        return in_array($ip, array_column($ipsBloquees, 'ip'));
    }

    // ──────────────────────────────────────────────────────────────────
    // E. RAPPORT DE SÉCURITÉ
    // ──────────────────────────────────────────────────────────────────

    /**
     * Génère un rapport de sécurité complet pour le dashboard admin.
     *
     * Contient :
     *   - Tentatives de connexion échouées (dernières 24h)
     *   - IPs suspectes (nombreux échecs)
     *   - Accès refusés (403)
     *   - Rate limits dépassés
     *   - Comptes verrouillés
     *   - État de la politique de sécurité
     *
     * @param  int  $heures  Fenêtre temporelle (défaut : 24h)
     */
    public function rapportSecurite(int $heures = 24): array
    {
        $debut = now()->subHours($heures);
        $config = $this->getConfig();

        // Comptage des événements de sécurité
        $evenementsSecurite = JournalSysteme::where('created_at', '>=', $debut)
            ->whereIn('action', [
                ActionJournal::CONNEXION_ECHEC->value,
                ActionJournal::ACCES_REFUSE->value,
                ActionJournal::RATE_LIMIT_DEPASSE->value,
                ActionJournal::IP_BLOQUEE->value,
            ])
            ->selectRaw('action, COUNT(*) as total')
            ->groupBy('action')
            ->pluck('total', 'action')
            ->all();

        // IPs avec le plus d'échecs de connexion
        $ipsEchecs = JournalSysteme::where('created_at', '>=', $debut)
            ->where('action', ActionJournal::CONNEXION_ECHEC->value)
            ->whereNotNull('adresse_ip')
            ->selectRaw('adresse_ip, COUNT(*) as nb_echecs')
            ->groupBy('adresse_ip')
            ->orderByDesc('nb_echecs')
            ->limit(10)
            ->get()
            ->map(fn ($r) => [
                'ip' => $r->adresse_ip,
                'nb_echecs' => (int) $r->nb_echecs,
                'bloquee' => $this->ipEstBloquee($r->adresse_ip),
            ])
            ->all();

        // Comptes ciblés (tentatives sur comptes inexistants)
        $comptesCibles = JournalSysteme::where('created_at', '>=', $debut)
            ->where('action', ActionJournal::CONNEXION_ECHEC->value)
            ->selectRaw("donnees->>'email' as email, COUNT(*) as total")
            ->groupByRaw("donnees->>'email'")
            ->orderByDesc('total')
            ->limit(10)
            ->get()
            ->map(fn ($r) => ['email' => $r->email, 'tentatives' => (int) $r->total])
            ->all();

        return [
            'fenetre_heures' => $heures,
            'debut_fenetre' => $debut->toIso8601String(),
            'evenements_securite' => $evenementsSecurite,
            'total_echecs_connexion' => (int) ($evenementsSecurite[ActionJournal::CONNEXION_ECHEC->value] ?? 0),
            'total_acces_refuses' => (int) ($evenementsSecurite[ActionJournal::ACCES_REFUSE->value] ?? 0),
            'total_rate_limit_depasse' => (int) ($evenementsSecurite[ActionJournal::RATE_LIMIT_DEPASSE->value] ?? 0),
            'ips_avec_echecs' => $ipsEchecs,
            'comptes_cibles' => $comptesCibles,
            'etat_politique' => [
                'nb_ips_bloquees' => count($config->ips_bloquees ?? []),
                'nb_ips_whitelist_admin' => count($config->ips_autorisees_admin ?? []),
                'verrouillage_apres_n_echecs' => $config->verrouillage_tentatives ?? 5,
                'double_auth_obligatoire' => (bool) ($config->double_auth_obligatoire ?? false),
            ],
            'calcule_le' => now()->toIso8601String(),
        ];
    }

    // ──────────────────────────────────────────────────────────────────
    // HELPERS PRIVÉS
    // ──────────────────────────────────────────────────────────────────

    /**
     * Récupère la configuration de sécurité courante
     * Crée une configuration par défaut si elle n'existe pas
     */
    private function getConfig(): ParametreSecurite
    {
        $config = ParametreSecurite::orderBy('created_at', 'desc')->first();

        if (! $config) {
            $config = ParametreSecurite::create([
                'mdp_longueur_min' => 8,
                'mdp_majuscule_requis' => true,
                'mdp_chiffre_requis' => true,
                'mdp_symbole_requis' => false,
                'mdp_expiration_jours' => 90,
                'session_duree_minutes' => 480,
                'session_max_simultanees' => 3,
                'verrouillage_tentatives' => 5,
                'verrouillage_duree_min' => 30,
                'rate_limit_requetes' => 60,
                'rate_limit_auth_tentatives' => 10,
                'double_auth_obligatoire' => false,
                'ips_bloquees' => [],
                'ips_autorisees_admin' => [],
            ]);
        }

        return $config;
    }
}
