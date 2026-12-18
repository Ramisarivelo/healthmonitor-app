<?php

namespace App\Services\Admin;

use App\Models\RequeteApi;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;

/**
 * ====================================================================
 * ServiceSurveillanceApi
 * ====================================================================
 *
 * Fournit toutes les métriques de monitoring de l'API HealthMonitor.
 * Les données sont issues de la table requetes_api, alimentée
 * automatiquement par MiddlewareSurveillanceApi.
 *
 * Fonctionnalités :
 *   - Vue d'ensemble temps réel (requêtes/min, taux d'erreur)
 *   - Tableau des endpoints les plus lents
 *   - Distribution des codes de réponse HTTP
 *   - Historique des erreurs 4xx/5xx
 *   - Activité par IP (détection de bots/scans)
 *   - Courbe de charge (requêtes par unité de temps)
 *   - Purge des métriques anciennes
 * ====================================================================
 */
class ServiceSurveillanceApi
{
    // ──────────────────────────────────────────────────────────────────
    // VUE D'ENSEMBLE
    // ──────────────────────────────────────────────────────────────────

    /**
     * Retourne le tableau de bord principal du monitoring API.
     *
     * Contient les indicateurs clés pour les dernières 24h :
     *   - Volume de requêtes
     *   - Taux d'erreur
     *   - Temps de réponse moyen / médian
     *   - Endpoints les plus appelés
     *   - Codes de réponse
     *
     * @param  int  $heures  Fenêtre temporelle (défaut : 24h)
     */
    public function tableauDeBord(int $heures = 24): array
    {
        $debut = now()->subHours($heures);

        // Volume global de requêtes dans la fenêtre
        $totalRequetes = RequeteApi::where('cree_a', '>=', $debut)->count();
        $totalErreurs = RequeteApi::where('cree_a', '>=', $debut)->where('est_erreur', true)->count();

        if ($totalRequetes === 0) {
            return $this->tableauDeBordVide($heures);
        }

        // Métriques de performance globales
        $performance = RequeteApi::where('cree_a', '>=', $debut)
            ->selectRaw('
                AVG(duree_ms) as duree_moyenne,
                MAX(duree_ms) as duree_max,
                MIN(duree_ms) as duree_min,
                PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY duree_ms) as p95_ms
            ')
            ->first();

        // Requêtes par minute (débit actuel)
        $reqDerniereMinute = RequeteApi::where('cree_a', '>=', now()->subMinute())->count();

        // Distribution des codes HTTP
        $parCodeStatut = RequeteApi::where('cree_a', '>=', $debut)
            ->selectRaw('code_statut, COUNT(*) as total')
            ->groupBy('code_statut')
            ->orderBy('code_statut')
            ->pluck('total', 'code_statut')
            ->all();

        // Top 10 endpoints les plus appelés
        $topEndpoints = RequeteApi::where('cree_a', '>=', $debut)
            ->whereNotNull('route_nom')
            ->selectRaw('route_nom, methode_http, COUNT(*) as total, AVG(duree_ms) as duree_moy, SUM(CASE WHEN est_erreur THEN 1 ELSE 0 END) as nb_erreurs')
            ->groupBy('route_nom', 'methode_http')
            ->orderByDesc('total')
            ->limit(10)
            ->get()
            ->map(fn ($r) => [
                'route' => $r->route_nom,
                'methode' => $r->methode_http,
                'nb_requetes' => (int) $r->total,
                'duree_moy_ms' => (int) round($r->duree_moy),
                'nb_erreurs' => (int) $r->nb_erreurs,
                'taux_erreur' => $r->total > 0
                    ? round(($r->nb_erreurs / $r->total) * 100, 1)
                    : 0,
            ])
            ->all();

        return [
            'fenetre_heures' => $heures,
            'debut_fenetre' => $debut->toIso8601String(),
            'total_requetes' => $totalRequetes,
            'total_erreurs' => $totalErreurs,
            'taux_erreur_pct' => round(($totalErreurs / $totalRequetes) * 100, 2),
            'requetes_par_minute' => $reqDerniereMinute,
            'performance' => [
                'duree_moyenne_ms' => (int) round($performance->duree_moyenne ?? 0),
                'duree_max_ms' => (int) ($performance->duree_max ?? 0),
                'duree_min_ms' => (int) ($performance->duree_min ?? 0),
                'p95_ms' => (int) round($performance->p95_ms ?? 0),
            ],
            'par_code_statut' => $parCodeStatut,
            'top_endpoints' => $topEndpoints,
            'calcule_le' => now()->toIso8601String(),
        ];
    }

    /**
     * Retourne la courbe de charge : nombre de requêtes par unité de temps.
     * Utilisé pour les graphiques de trafic dans Flutter.
     *
     * @param  int  $heures  Fenêtre temporelle
     * @param  string  $granularite  'minute' | 'heure' | 'jour'
     * @return array Tableau de points {heure, total, erreurs}
     */
    public function courbeDeTrafic(int $heures = 24, string $granularite = 'heure'): array
    {
        $debut = now()->subHours($heures);

        // Format de troncature selon la granularité
        $truncFormat = match ($granularite) {
            'minute' => "DATE_TRUNC('minute', cree_a)",
            'jour' => "DATE_TRUNC('day', cree_a)",
            default => "DATE_TRUNC('hour', cree_a)",
        };

        return RequeteApi::where('cree_a', '>=', $debut)
            ->selectRaw("{$truncFormat} as periode, COUNT(*) as total, SUM(CASE WHEN est_erreur THEN 1 ELSE 0 END) as erreurs, AVG(duree_ms) as duree_moy")
            ->groupByRaw($truncFormat)
            ->orderByRaw($truncFormat)
            ->get()
            ->map(fn ($r) => [
                'periode' => $r->periode,
                'total' => (int) $r->total,
                'erreurs' => (int) $r->erreurs,
                'duree_moy_ms' => (int) round($r->duree_moy),
            ])
            ->all();
    }

    /**
     * Retourne les endpoints les plus lents sur une période.
     * Aide à identifier les optimisations nécessaires.
     *
     * @param  int  $seuilMs  Seuil de lenteur en ms
     */
    public function endpointsLents(int $heures = 24, int $seuilMs = 500): array
    {
        $debut = now()->subHours($heures);

        return RequeteApi::where('cree_a', '>=', $debut)
            ->where('duree_ms', '>', $seuilMs)
            ->whereNotNull('route_nom')
            ->selectRaw('route_nom, methode_http, COUNT(*) as nb_lentes, AVG(duree_ms) as duree_moy, MAX(duree_ms) as duree_max')
            ->groupBy('route_nom', 'methode_http')
            ->orderByDesc('duree_moy')
            ->limit(20)
            ->get()
            ->map(fn ($r) => [
                'route' => $r->route_nom,
                'methode' => $r->methode_http,
                'nb_lentes' => (int) $r->nb_lentes,
                'duree_moy_ms' => (int) round($r->duree_moy),
                'duree_max_ms' => (int) $r->duree_max,
            ])
            ->all();
    }

    /**
     * Retourne l'historique paginé des erreurs API.
     *
     * @param  array  $filtres  ['code_statut' => int, 'route' => string, 'ip' => string]
     */
    public function historiqueErreurs(array $filtres = [], int $parPage = 30): LengthAwarePaginator
    {
        $requete = RequeteApi::where('est_erreur', true)
            ->with(['utilisateur:id,nom,prenom'])
            ->orderBy('cree_a', 'desc');

        if (! empty($filtres['code_statut'])) {
            $requete->where('code_statut', $filtres['code_statut']);
        }
        if (! empty($filtres['route'])) {
            $requete->where('route_nom', $filtres['route']);
        }
        if (! empty($filtres['ip'])) {
            $requete->where('adresse_ip', $filtres['ip']);
        }

        return $requete->paginate($parPage);
    }

    /**
     * Retourne l'activité par IP (top IPs par volume de requêtes).
     * Permet de détecter les bots, scans et abus.
     */
    public function activiteParIp(int $heures = 24, int $limite = 20): array
    {
        $debut = now()->subHours($heures);

        return RequeteApi::where('cree_a', '>=', $debut)
            ->whereNotNull('adresse_ip')
            ->selectRaw('adresse_ip, COUNT(*) as total, SUM(CASE WHEN est_erreur THEN 1 ELSE 0 END) as erreurs, AVG(duree_ms) as duree_moy')
            ->groupBy('adresse_ip')
            ->orderByDesc('total')
            ->limit($limite)
            ->get()
            ->map(fn ($r) => [
                'ip' => $r->adresse_ip,
                'total' => (int) $r->total,
                'erreurs' => (int) $r->erreurs,
                'duree_moy_ms' => (int) round($r->duree_moy),
            ])
            ->all();
    }

    /**
     * Purge les métriques API antérieures à N jours.
     *
     * @return int Nombre de lignes supprimées
     */
    public function purger(int $retenirJours = 30): int
    {
        $dateLimit = now()->subDays($retenirJours);
        $nombre = RequeteApi::where('cree_a', '<', $dateLimit)->count();
        RequeteApi::where('cree_a', '<', $dateLimit)->delete();

        return $nombre;
    }

    /**
     * Retourne un tableau de bord vide quand aucune donnée n'est disponible.
     */
    private function tableauDeBordVide(int $heures): array
    {
        return [
            'fenetre_heures' => $heures,
            'debut_fenetre' => now()->subHours($heures)->toIso8601String(),
            'total_requetes' => 0,
            'total_erreurs' => 0,
            'taux_erreur_pct' => 0,
            'requetes_par_minute' => 0,
            'performance' => ['duree_moyenne_ms' => 0, 'duree_max_ms' => 0, 'duree_min_ms' => 0, 'p95_ms' => 0],
            'par_code_statut' => [],
            'top_endpoints' => [],
            'calcule_le' => now()->toIso8601String(),
        ];
    }
}
