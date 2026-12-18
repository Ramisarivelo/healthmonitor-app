<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Middleware VerifierStatutCompte
 *
 * Vérifie à chaque requête authentifiée que le compte est toujours actif.
 * Scénario : un admin suspend un compte → l'utilisateur est immédiatement
 * bloqué à la prochaine requête, même si son token est encore valide.
 *
 * À placer après le middleware 'auth:sanctum' dans la chaîne.
 */
class VerifierStatutCompte
{
    public function handle(Request $request, Closure $next): Response
    {
        $utilisateur = $request->user();

        if (! $utilisateur) {
            return $next($request);
        }

        if (! $utilisateur->estActif()) {
            $utilisateur->currentAccessToken()->delete();

            return response()->json([
                'succes' => false,
                'message' => "Votre compte est {$utilisateur->statut->value}. Accès refusé.",
            ], 403);
        }

        return $next($request);
    }
}
