<?php

namespace App\Http\Middleware;

use App\Models\RequeteApi;
use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Symfony\Component\HttpFoundation\Response;

class MiddlewareSurveillanceApi
{
    public function handle(Request $request, Closure $next): Response
    {
        $start = hrtime(true);
        $response = $next($request);
        $route = $request->route();

        // A route template never includes path values, query strings or submitted data.
        try {
            RequeteApi::create([
                'methode_http' => $request->method(),
                'url' => $route?->uri() ?? 'api',
                'route_nom' => $route?->getName() ?? $route?->uri(),
                'code_statut' => $response->getStatusCode(),
                'duree_ms' => (int) round((hrtime(true) - $start) / 1_000_000),
                'taille_reponse' => strlen((string) $response->getContent()),
                'est_erreur' => $response->getStatusCode() >= 400,
                'cree_a' => now(),
            ]);
        } catch (\Throwable $error) {
            Log::warning('Échec de la mesure des performances API.', ['exception' => $error::class]);
        }

        return $response;
    }
}
