<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Middleware VerifierRole — Contrôle d'accès basé sur les rôles (RBAC).
 *
 * Utilisation dans les routes :
 *   ->middleware('role:admin')
 *   ->middleware('role:admin,medecin')  (l'un OU l'autre)
 *
 * À utiliser APRÈS auth:sanctum dans la chaîne de middlewares.
 */
class VerifierRole
{
    public function handle(Request $request, Closure $next, string ...$roles): Response
    {
        if (! $request->user()) {
            return response()->json([
                'succes' => false,
                'message' => 'Non authentifié.',
            ], 401);
        }

        $user = $request->user();

        // ✅ CORRECTION F-3 : Comparaison robuste des rôles (enum ou string)
        $roleValue = $user->role instanceof \BackedEnum ? $user->role->value : $user->role;

        if (! in_array($roleValue, $roles)) {
            return response()->json([
                'succes' => false,
                'message' => 'Accès refusé. Vous n\'avez pas les droits nécessaires pour cette action.',
            ], 403);
        }

        return $next($request);
    }
}
