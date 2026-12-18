<?php

namespace App\Services\Admin;

use App\Enums\ActionJournal;
use App\Models\JournalSysteme;
use Carbon\Carbon;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Support\Facades\Request;

/**
 * ====================================================================
 * ServiceJournalisation
 * ====================================================================
 *
 * Service centralisé pour écrire et consulter les journaux système.
 *
 * Responsabilités :
 *   A. Écriture — journaliser() : point d'entrée unique pour créer
 *      une entrée de journal depuis n'importe quel autre service.
 *
 *   B. Lecture — méthodes de consultation pour le dashboard admin :
 *      liste paginée, filtres, statistiques, activité récente.
 *
 *   C. Maintenance — purger() : suppression des anciens logs
 *      (appelée par la commande PurgerAnciensLogs).
 *
 * Principe SOLID — SRP :
 *   Ce service ne fait QUE la journalisation.
 *   L'authentification, les alertes, les vitaux — chacun est dans
 *   son propre service.
 *
 * Principe SOLID — OCP :
 *   Ajouter un nouveau type d'action ne nécessite que d'ajouter
 *   un case dans l'enum ActionJournal — ce service ne change pas.
 * ====================================================================
 */
class ServiceJournalisation
{
    /**
     * Crée une entrée dans le journal système.
     *
     * Méthode principale — appelée depuis tous les autres services
     * pour tracer les événements métier importants.
     *
     * @param  ActionJournal  $action  L'action effectuée
     * @param  string|null  $utilisateurId  UUID de l'acteur (null = système)
     * @param  string|null  $message  Description lisible en français
     * @param  array  $contexte  Données complémentaires (JSON)
     * @param  string|null  $adresseIp  IP source (null = extraite de la requête)
     * @return JournalSysteme L'entrée créée
     */
    public function journaliser(
        ActionJournal $action,
        ?string $utilisateurId = null,
        ?string $message = null,
        array $contexte = [],
        ?string $adresseIp = null
    ): JournalSysteme {

        return JournalSysteme::create([
            'utilisateur_id' => $utilisateurId,
            'action' => $action->value,
            'categorie' => $action->categorie(),
            'severite' => $action->severite(),
            'message' => $message ?? $action->libelle(),
            'contexte' => ! empty($contexte) ? $contexte : null,
            'adresse_ip' => $adresseIp ?? Request::ip(),
            'agent_utilisateur' => Request::userAgent(),
            'route' => Request::route()?->getName(),
            'methode_http' => Request::method(),
            'cree_a' => now(),
        ]);
    }

    // ──────────────────────────────────────────────────────────────────
    // CONSULTATION DES LOGS (dashboard admin)
    // ──────────────────────────────────────────────────────────────────

    /**
     * Retourne la liste paginée des entrées du journal système.
     *
     * Filtres supportés :
     *   - categorie    : auth | utilisateur | medical | systeme | securite
     *   - severite     : info | warning | danger
     *   - action       : valeur de ActionJournal
     *   - utilisateur_id : UUID de l'utilisateur
     *   - adresse_ip   : IP filtrée
     *   - date_debut   : début de la plage temporelle
     *   - date_fin     : fin de la plage temporelle
     *   - recherche    : texte dans le message (ILIKE)
     *
     * @param  array  $filtres  Critères de filtrage
     * @param  int  $parPage  Pagination (défaut : 50)
     */
    public function lister(array $filtres = [], int $parPage = 50): LengthAwarePaginator
    {
        $requete = JournalSysteme::with(['utilisateur:id,nom,prenom,role'])
            ->orderBy('cree_a', 'desc');

        // Filtre par catégorie
        if (! empty($filtres['categorie'])) {
            $requete->where('categorie', $filtres['categorie']);
        }

        // Filtre par sévérité
        if (! empty($filtres['severite'])) {
            $requete->where('severite', $filtres['severite']);
        }

        // Filtre par action spécifique
        if (! empty($filtres['action'])) {
            $requete->where('action', $filtres['action']);
        }

        // Filtre par utilisateur
        if (! empty($filtres['utilisateur_id'])) {
            $requete->where('utilisateur_id', $filtres['utilisateur_id']);
        }

        // Filtre par IP
        if (! empty($filtres['adresse_ip'])) {
            $requete->where('adresse_ip', $filtres['adresse_ip']);
        }

        // Filtre par plage de dates
        if (! empty($filtres['date_debut'])) {
            $requete->where('cree_a', '>=',
                Carbon::parse($filtres['date_debut'])->startOfDay()
            );
        }
        if (! empty($filtres['date_fin'])) {
            $requete->where('cree_a', '<=',
                Carbon::parse($filtres['date_fin'])->endOfDay()
            );
        }

        // Recherche textuelle dans le message
        if (! empty($filtres['recherche'])) {
            $terme = '%'.$filtres['recherche'].'%';
            $requete->where('message', 'ILIKE', $terme);
        }

        return $requete->paginate($parPage);
    }

    /**
     * Retourne les statistiques agrégées des logs pour le dashboard.
     *
     * Utilisé pour les graphiques et indicateurs du module admin.
     *
     * @param  int  $jours  Fenêtre temporelle en jours (défaut : 7)
     */
    public function statistiques(int $jours = 7): array
    {
        $debut = now()->subDays($jours - 1)->startOfDay();

        // Comptage global par sévérité sur la période
        $parSeverite = JournalSysteme::where('cree_a', '>=', $debut)
            ->selectRaw('severite, COUNT(*) as total')
            ->groupBy('severite')
            ->pluck('total', 'severite')
            ->all();

        // Comptage par catégorie sur la période
        $parCategorie = JournalSysteme::where('cree_a', '>=', $debut)
            ->selectRaw('categorie, COUNT(*) as total')
            ->groupBy('categorie')
            ->pluck('total', 'categorie')
            ->all();

        // Activité par jour (pour le graphique temporel)
        $parJour = JournalSysteme::where('cree_a', '>=', $debut)
            ->selectRaw('DATE(cree_a) as jour, COUNT(*) as total')
            ->groupBy('jour')
            ->orderBy('jour')
            ->get()
            ->map(fn ($r) => ['jour' => $r->jour, 'total' => (int) $r->total])
            ->all();

        // IPs les plus actives (top 10 — utile pour détecter les scans)
        $topIps = JournalSysteme::where('cree_a', '>=', $debut)
            ->whereNotNull('adresse_ip')
            ->selectRaw('adresse_ip, COUNT(*) as total')
            ->groupBy('adresse_ip')
            ->orderByDesc('total')
            ->limit(10)
            ->pluck('total', 'adresse_ip')
            ->all();

        // Tentatives de connexion échouées (indicateur sécurité)
        $tentativesEchouees = JournalSysteme::where('cree_a', '>=', $debut)
            ->where('action', 'connexion_echec')
            ->count();

        return [
            'periode_jours' => $jours,
            'debut_periode' => $debut->toDateString(),
            'total_periode' => array_sum($parSeverite),
            'par_severite' => [
                'info' => (int) ($parSeverite['info'] ?? 0),
                'warning' => (int) ($parSeverite['warning'] ?? 0),
                'danger' => (int) ($parSeverite['danger'] ?? 0),
            ],
            'par_categorie' => $parCategorie,
            'activite_par_jour' => $parJour,
            'top_ips' => $topIps,
            'tentatives_echec_connexion' => $tentativesEchouees,
        ];
    }

    /**
     * Retourne les N entrées les plus récentes.
     * Utilisé pour le flux "temps réel" du dashboard admin.
     *
     * @param  int  $nombre  Nombre d'entrées (défaut : 20)
     */
    public function activiteRecente(int $nombre = 20): Collection
    {
        return JournalSysteme::with(['utilisateur:id,nom,prenom,role'])
            ->orderBy('cree_a', 'desc')
            ->limit($nombre)
            ->get();
    }

    /**
     * Retourne les tentatives suspectes groupées par IP.
     * Une IP ayant > N échecs en M minutes est suspecte.
     *
     * @param  int  $seuilEchecs  Nombre d'échecs minimum pour être signalée
     * @param  int  $fenetreMinutes  Fenêtre temporelle
     */
    public function ipsSuspectes(int $seuilEchecs = 5, int $fenetreMinutes = 10): array
    {
        $debut = now()->subMinutes($fenetreMinutes);

        return JournalSysteme::where('cree_a', '>=', $debut)
            ->whereIn('action', ['connexion_echec', 'acces_refuse', 'rate_limit_depasse'])
            ->whereNotNull('adresse_ip')
            ->selectRaw('adresse_ip, COUNT(*) as nb_echecs, MAX(cree_a) as derniere_tentative')
            ->groupBy('adresse_ip')
            ->having('nb_echecs', '>=', $seuilEchecs)
            ->orderByDesc('nb_echecs')
            ->get()
            ->map(fn ($r) => [
                'ip' => $r->adresse_ip,
                'nb_echecs' => (int) $r->nb_echecs,
                'derniere_tentative' => $r->derniere_tentative,
            ])
            ->all();
    }

    // ──────────────────────────────────────────────────────────────────
    // MAINTENANCE
    // ──────────────────────────────────────────────────────────────────

    /**
     * Purge les entrées du journal antérieures à N jours.
     * Appelée par la commande console PurgerAnciensLogs.
     *
     * Retourne le nombre de lignes supprimées pour le rapport.
     *
     * @param  int  $retenirJours  Durée de rétention en jours (défaut : 90)
     */
    public function purger(int $retenirJours = 90): int
    {
        $dateLimit = now()->subDays($retenirJours);

        $nombre = JournalSysteme::where('cree_a', '<', $dateLimit)->count();

        JournalSysteme::where('cree_a', '<', $dateLimit)->delete();

        // Auto-journalisation de la purge (avec l'heure et le volume)
        $this->journaliser(
            ActionJournal::LOGS_PURGES,
            null,
            "Purge des journaux : {$nombre} entrées supprimées (antérieures au {$dateLimit->toDateString()}).",
            ['lignes_supprimees' => $nombre, 'retention_jours' => $retenirJours]
        );

        return $nombre;
    }
}
