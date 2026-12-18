<?php

namespace App\Http\Controllers\Api\Admin;

use App\Http\Controllers\Controller;
use App\Http\Requests\Admin\RequeteConfigurationSecurite;
use App\Services\Admin\ServiceConfigurationSecurite;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * ====================================================================
 * AdminConfigurationSecuriteController
 * ====================================================================
 *
 * Gestion de la politique de sécurité (admin).
 * Routes : /api/admin/config/securite
 */
class AdminConfigurationSecuriteController extends Controller
{
    public function __construct(
        private readonly ServiceConfigurationSecurite $service
    ) {}

    /**
     * GET /api/admin/config/securite
     */
    public function afficher(): JsonResponse
    {
        $politique = $this->service->obtenirPolitique();

        return response()->json([
            'succes' => true,
            'donnees' => $politique,
        ]);
    }

    /**
     * PUT /api/admin/config/securite
     */
    public function mettreAJour(RequeteConfigurationSecurite $request): JsonResponse
    {
        $politique = $this->service->mettreAJourPolitique(
            $request->validated(),
            $request->user()
        );

        return response()->json([
            'succes' => true,
            'message' => 'Politique de sécurité mise à jour.',
            'donnees' => $politique,
        ]);
    }

    /**
     * POST /api/admin/config/securite/ip/bloquer
     */
    public function bloquerIp(Request $request): JsonResponse
    {
        $request->validate([
            'ip' => ['required', 'ip'],
            'raison' => ['nullable', 'string', 'max:255'],
        ]);

        $liste = $this->service->bloquerIp(
            $request->get('ip'),
            $request->get('raison'),
            $request->user()
        );

        return response()->json([
            'succes' => true,
            'message' => "IP {$request->get('ip')} bloquée.",
            'donnees' => ['ips_bloquees' => $liste],
        ]);
    }

    /**
     * POST /api/admin/config/securite/ip/debloquer
     */
    public function debloquerIp(Request $request): JsonResponse
    {
        $request->validate([
            'ip' => ['required', 'ip'],
        ]);

        $liste = $this->service->debloquerIp(
            $request->get('ip'),
            $request->user()
        );

        return response()->json([
            'succes' => true,
            'message' => "IP {$request->get('ip')} débloquée.",
            'donnees' => ['ips_bloquees' => $liste],
        ]);
    }

    /**
     * GET /api/admin/config/securite/rapport
     */
    public function rapport(Request $request): JsonResponse
    {
        $heures = (int) $request->get('heures', 24);
        $rapport = $this->service->rapportSecurite($heures);

        return response()->json([
            'succes' => true,
            'donnees' => $rapport,
        ]);
    }
}
