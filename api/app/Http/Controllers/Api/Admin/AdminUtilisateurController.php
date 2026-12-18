<?php

namespace App\Http\Controllers\Api\Admin;

use App\Http\Controllers\Controller;
use App\Models\Utilisateur;
use App\Services\UtilisateurService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * ====================================================================
 * AdminUtilisateurController
 * ====================================================================
 *
 * Gestion avancée des utilisateurs (admin).
 * Routes : /api/admin/utilisateurs
 *
 * Note : La plupart des fonctionnalités sont déjà dans UtilisateurController.
 * Ce contrôleur est une extension pour des actions spécifiques admin.
 */
class AdminUtilisateurController extends Controller
{
    public function __construct(
        private readonly UtilisateurService $utilisateurService
    ) {}

    /**
     * GET /api/admin/utilisateurs
     * Liste paginée (avec plus de filtres que la version standard).
     */
    public function index(Request $request): JsonResponse
    {
        $filtres = $request->only(['role', 'statut', 'recherche', 'date_debut', 'date_fin']);
        $parPage = (int) $request->get('par_page', 15);

        $utilisateurs = $this->utilisateurService->listerTous($parPage, $filtres);

        return response()->json([
            'succes' => true,
            'donnees' => $utilisateurs->items(),
            'meta' => [
                'total' => $utilisateurs->total(),
                'page_courante' => $utilisateurs->currentPage(),
                'par_page' => $utilisateurs->perPage(),
                'derniere_page' => $utilisateurs->lastPage(),
            ],
        ]);
    }

    /**
     * GET /api/admin/utilisateurs/statistiques
     * Statistiques des utilisateurs.
     */
    public function statistiques(): JsonResponse
    {
        $stats = [
            'total' => Utilisateur::count(),
            'par_role' => Utilisateur::selectRaw('role, COUNT(*) as total')->groupBy('role')->pluck('total', 'role'),
            'par_statut' => Utilisateur::selectRaw('statut, COUNT(*) as total')->groupBy('statut')->pluck('total', 'statut'),
            'nouveaux_7j' => Utilisateur::where('created_at', '>=', now()->subDays(7))->count(),
        ];

        return response()->json([
            'succes' => true,
            'donnees' => $stats,
        ]);
    }

    /**
     * POST /api/admin/utilisateurs/{id}/impersonate
     * (Optionnel) Permet à l'admin de se connecter en tant qu'utilisateur.
     */
    public function impersonate(string $id, Request $request): JsonResponse
    {
        // Cette fonctionnalité nécessite un mécanisme spécial
        // Pour l'instant, on ne l'implémente pas.
        return response()->json([
            'succes' => false,
            'message' => 'Fonctionnalité non implémentée.',
        ], 501);
    }
}
