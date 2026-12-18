<?php

namespace App\Http\Controllers\Api\Admin;

use App\Http\Controllers\Controller;
use App\Services\DashboardAdminService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;

/**
 * ============================================================
 * DashboardAdminController
 * ============================================================
 *
 * Routes (toutes protégées auth:sanctum + role:admin) :
 *   GET /api/admin/dashboard            → index()
 *   GET /api/admin/dashboard/stats      → statistiques()
 *   GET /api/admin/dashboard/alertes    → alertes()
 *   GET /api/admin/dashboard/score      → score()
 *   GET /api/admin/dashboard/activites  → activites()
 *   GET /api/admin/dashboard/tendances  → tendances()
 *
 * CORRECTION : toutes les méthodes sont entourées d'un try/catch
 * global qui retourne une réponse JSON propre au lieu d'un 500
 * non structuré, ce qui permettait à Flutter d'afficher
 * "Erreur serveur" sans aucune information utile.
 */
class DashboardAdminController extends Controller
{
    public function __construct(
        private readonly DashboardAdminService $service
    ) {}

    // -------------------------------------------------------------------------
    // GET /api/admin/dashboard
    // -------------------------------------------------------------------------

    public function index(Request $request): JsonResponse
    {
        try {
            $donnees = $this->service->tableauDeBordComplet();

            return $this->succes($donnees);
        } catch (\Throwable $e) {
            return $this->erreur($e, 'Impossible de charger le tableau de bord admin.');
        }
    }

    // -------------------------------------------------------------------------
    // GET /api/admin/dashboard/stats
    // -------------------------------------------------------------------------

    public function statistiques(Request $request): JsonResponse
    {
        try {
            return $this->succes($this->service->compteursUtilisateurs());
        } catch (\Throwable $e) {
            return $this->erreur($e, 'Impossible de charger les statistiques utilisateurs.');
        }
    }

    // -------------------------------------------------------------------------
    // GET /api/admin/dashboard/alertes
    // -------------------------------------------------------------------------

    public function alertes(Request $request): JsonResponse
    {
        try {
            return $this->succes($this->service->compteursAlertes());
        } catch (\Throwable $e) {
            return $this->erreur($e, 'Impossible de charger les compteurs d\'alertes.');
        }
    }

    // -------------------------------------------------------------------------
    // GET /api/admin/dashboard/score
    // -------------------------------------------------------------------------

    public function score(Request $request): JsonResponse
    {
        try {
            return $this->succes($this->service->scoreGlobal());
        } catch (\Throwable $e) {
            return $this->erreur($e, 'Impossible de calculer le score global.');
        }
    }

    // -------------------------------------------------------------------------
    // GET /api/admin/dashboard/activites?nombre=10
    // -------------------------------------------------------------------------

    public function activites(Request $request): JsonResponse
    {
        try {
            $nombre = (int) $request->query('nombre', 10);
            $nombre = max(1, min($nombre, 50));

            return $this->succes($this->service->activitesRecentes($nombre));
        } catch (\Throwable $e) {
            return $this->erreur($e, 'Impossible de charger les activités récentes.');
        }
    }

    // -------------------------------------------------------------------------
    // GET /api/admin/dashboard/tendances
    // -------------------------------------------------------------------------

    public function tendances(Request $request): JsonResponse
    {
        try {
            return $this->succes($this->service->tendancesUtilisateurs());
        } catch (\Throwable $e) {
            return $this->erreur($e, 'Impossible de charger les tendances.');
        }
    }

    // =========================================================================
    // HELPERS PRIVÉS
    // =========================================================================

    private function succes(mixed $donnees): JsonResponse
    {
        return response()->json([
            'succes' => true,
            'donnees' => $donnees,
        ], 200);
    }

    /**
     * ✅ CORRECTION F-4 : Sécurisation des messages d'erreur.
     * En production, on ne renvoie pas le détail de l'exception.
     * On génère un identifiant de référence pour le suivi.
     */
    private function erreur(\Throwable $e, string $message): JsonResponse
    {
        Log::error('[DashboardAdminController] '.__FUNCTION__, ['exception' => $e::class]);

        // ✅ Sécurisation : ne pas exposer le message d'erreur en production
        $debugInfo = null;
        if (config('app.debug')) {
            $debugInfo = $e->getMessage();
        } else {
            // Générer un identifiant de référence pour suivre l'erreur
            $reference = 'ERR-'.substr(md5($e->getMessage().microtime()), 0, 8);
            $debugInfo = "Référence interne : {$reference}";
        }

        return response()->json([
            'succes' => false,
            'message' => $message,
            'debug' => $debugInfo,
        ], 500);
    }
}
