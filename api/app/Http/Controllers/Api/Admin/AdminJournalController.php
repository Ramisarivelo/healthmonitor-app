<?php

namespace App\Http\Controllers\Api\Admin;

use App\Http\Controllers\Controller;
use App\Repositories\Admin\RepositoryJournal;
use App\Services\Admin\ServiceSurveillanceApi;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * ====================================================================
 * AdminJournalController
 * ====================================================================
 *
 * Consultation et gestion des journaux système et d'audit.
 * Routes : /api/admin/logs/systeme, /api/admin/logs/audit, /api/admin/logs/api
 */
class AdminJournalController extends Controller
{
    public function __construct(
        private readonly RepositoryJournal $repository
    ) {}

    /**
     * GET /api/admin/logs/systeme
     */
    public function systeme(Request $request): JsonResponse
    {
        $filtres = $request->only([
            'categorie', 'severite', 'action', 'utilisateur_id',
            'adresse_ip', 'date_debut', 'date_fin', 'recherche',
        ]);
        $parPage = (int) $request->get('par_page', 50);

        $logs = $this->repository->listerSysteme($filtres, $parPage);

        return response()->json([
            'succes' => true,
            'donnees' => $logs->items(),
            'meta' => [
                'total' => $logs->total(),
                'page_courante' => $logs->currentPage(),
                'par_page' => $logs->perPage(),
                'derniere_page' => $logs->lastPage(),
            ],
        ]);
    }

    /**
     * GET /api/admin/logs/audit
     */
    public function audit(Request $request): JsonResponse
    {
        $filtres = $request->only([
            'table_concernee', 'action', 'utilisateur_id',
            'date_debut', 'date_fin',
        ]);
        $parPage = (int) $request->get('par_page', 50);

        $logs = $this->repository->listerAudit($filtres, $parPage);

        return response()->json([
            'succes' => true,
            'donnees' => $logs->items(),
            'meta' => [
                'total' => $logs->total(),
                'page_courante' => $logs->currentPage(),
                'par_page' => $logs->perPage(),
                'derniere_page' => $logs->lastPage(),
            ],
        ]);
    }

    /**
     * GET /api/admin/logs/api
     */
    public function api(Request $request): JsonResponse
    {
        // Utiliser le ServiceSurveillanceApi pour les requêtes API
        $service = app(ServiceSurveillanceApi::class);
        $filtres = $request->only(['code_statut', 'route', 'ip']);
        $parPage = (int) $request->get('par_page', 30);

        $logs = $service->historiqueErreurs($filtres, $parPage);

        return response()->json([
            'succes' => true,
            'donnees' => $logs->items(),
            'meta' => [
                'total' => $logs->total(),
                'page_courante' => $logs->currentPage(),
                'par_page' => $logs->perPage(),
                'derniere_page' => $logs->lastPage(),
            ],
        ]);
    }

    /**
     * POST /api/admin/logs/purger
     */
    public function purger(Request $request): JsonResponse
    {
        $jours = (int) $request->get('jours', 90);
        $resultat = $this->repository->purger($jours);

        return response()->json([
            'succes' => true,
            'message' => "Purge effectuée : {$resultat['systeme']} logs système, {$resultat['audit']} logs audit supprimés.",
            'donnees' => $resultat,
        ]);
    }

    /**
     * GET /api/admin/logs/statistiques
     */
    public function statistiques(Request $request): JsonResponse
    {
        $jours = (int) $request->get('jours', 7);
        $stats = $this->repository->statistiques($jours);

        return response()->json([
            'succes' => true,
            'donnees' => $stats,
        ]);
    }
}
