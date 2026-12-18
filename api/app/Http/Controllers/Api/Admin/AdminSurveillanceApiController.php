<?php

namespace App\Http\Controllers\Api\Admin;

use App\Http\Controllers\Controller;
use App\Services\Admin\ServiceSurveillanceApi;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * ====================================================================
 * AdminSurveillanceApiController
 * ====================================================================
 *
 * Monitoring de l'API : performances, endpoints, erreurs.
 * Routes : /api/admin/surveillance
 */
class AdminSurveillanceApiController extends Controller
{
    public function __construct(
        private readonly ServiceSurveillanceApi $service
    ) {}

    /**
     * GET /api/admin/surveillance/dashboard
     */
    public function dashboard(Request $request): JsonResponse
    {
        $heures = (int) $request->get('heures', 24);
        $dashboard = $this->service->tableauDeBord($heures);

        return response()->json([
            'succes' => true,
            'donnees' => $dashboard,
        ]);
    }

    /**
     * GET /api/admin/surveillance/trafic
     */
    public function trafic(Request $request): JsonResponse
    {
        $heures = (int) $request->get('heures', 24);
        $granularite = $request->get('granularite', 'heure');
        $courbe = $this->service->courbeDeTrafic($heures, $granularite);

        return response()->json([
            'succes' => true,
            'donnees' => $courbe,
        ]);
    }

    /**
     * GET /api/admin/surveillance/endpoints-lents
     */
    public function endpointsLents(Request $request): JsonResponse
    {
        $heures = (int) $request->get('heures', 24);
        $seuil = (int) $request->get('seuil_ms', 500);
        $lents = $this->service->endpointsLents($heures, $seuil);

        return response()->json([
            'succes' => true,
            'donnees' => $lents,
        ]);
    }

    /**
     * GET /api/admin/surveillance/erreurs
     */
    public function erreurs(Request $request): JsonResponse
    {
        $filtres = $request->only(['code_statut', 'route', 'ip']);
        $parPage = (int) $request->get('par_page', 30);
        $erreurs = $this->service->historiqueErreurs($filtres, $parPage);

        return response()->json([
            'succes' => true,
            'donnees' => $erreurs->items(),
            'meta' => [
                'total' => $erreurs->total(),
                'page_courante' => $erreurs->currentPage(),
                'par_page' => $erreurs->perPage(),
                'derniere_page' => $erreurs->lastPage(),
            ],
        ]);
    }

    /**
     * GET /api/admin/surveillance/activite-ip
     */
    public function activiteIp(Request $request): JsonResponse
    {
        $heures = (int) $request->get('heures', 24);
        $limite = (int) $request->get('limite', 20);
        $activite = $this->service->activiteParIp($heures, $limite);

        return response()->json([
            'succes' => true,
            'donnees' => $activite,
        ]);
    }

    /**
     * POST /api/admin/surveillance/purger
     */
    public function purger(Request $request): JsonResponse
    {
        $jours = (int) $request->get('jours', 30);
        $nb = $this->service->purger($jours);

        return response()->json([
            'succes' => true,
            'message' => "$nb requêtes API supprimées.",
        ]);
    }
}
