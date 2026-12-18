<?php

use App\Http\Middleware\MiddlewareSurveillanceApi;
use App\Http\Middleware\VerifierRole;
use App\Http\Middleware\VerifierStatutCompte;
use Illuminate\Auth\Access\AuthorizationException;
use Illuminate\Auth\AuthenticationException;
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Http\Exceptions\ThrottleRequestsException;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;
use Symfony\Component\HttpKernel\Exception\MethodNotAllowedHttpException;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;

/*
|--------------------------------------------------------------------------
| Bootstrap de l'Application — HealthMonitor
|--------------------------------------------------------------------------
|
| Configuration centralisée de :
|   - Routes (web, api, console)
|   - Middlewares (global, alias)
|   - Gestion des exceptions (format JSON unifié)
|
| CORRECTIONS APPLIQUÉES :
|   ✅ MiddlewareSurveillanceApi enregistré dans le groupe 'api'
|   ✅ Tous les middlewares alias déclarés (verifier_statut, role)
|   ✅ Gestion des exceptions en format JSON pour l'API
|   ✅ CORS configuré pour Flutter Web
*/

return Application::configure(basePath: dirname(__DIR__))
    // ──────────────────────────────────────────────────────────────────────────
    // ROUTES
    // ──────────────────────────────────────────────────────────────────────────
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
    )

    // ──────────────────────────────────────────────────────────────────────────
    // MIDDLEWARES
    // ──────────────────────────────────────────────────────────────────────────
    ->withMiddleware(function (Middleware $middleware) {

        // ── Middleware global (toutes les requêtes API) ────────────────────
        // ✅ CORRECTION : Surveillance API enregistré pour monitorer chaque requête
        $middleware->appendToGroup('api', [
            MiddlewareSurveillanceApi::class,
        ]);

        // ── Middlewares alias (utilisables dans les routes) ─────────────────
        $middleware->alias([
            // Vérification du statut du compte (actif/inactif/suspendu)
            // Usage: ->middleware('verifier_statut_compte')
            'verifier_statut_compte' => VerifierStatutCompte::class,

            // Vérification du rôle (RBAC)
            // Usage: ->middleware('role:admin') ou ->middleware('role:admin,medecin')
            'role' => VerifierRole::class,
        ]);

        // ── CORS (permet les requêtes Flutter Web en localhost) ─────────────
        // Active les cookies et les sessions pour les requêtes stateful
        $middleware->statefulApi();

        // ── Validation des variables d'environnement ────────────────────────
        // Vérifie que APP_KEY est définie en production
        // (déjà géré par Laravel par défaut)

    })

    // ──────────────────────────────────────────────────────────────────────────
    // GESTION DES EXCEPTIONS — Format JSON unifié
    // ──────────────────────────────────────────────────────────────────────────
    ->withExceptions(function (Exceptions $exceptions) {

        // ── 404 — Route ou ressource introuvable ──────────────────────────
        $exceptions->render(function (NotFoundHttpException $e, Request $request) {
            if ($request->expectsJson() || $request->is('api/*')) {
                return response()->json([
                    'succes' => false,
                    'message' => 'Route ou ressource introuvable.',
                ], 404);
            }
        });

        // ── 405 — Méthode HTTP non autorisée ──────────────────────────────
        $exceptions->render(function (MethodNotAllowedHttpException $e, Request $request) {
            if ($request->expectsJson() || $request->is('api/*')) {
                return response()->json([
                    'succes' => false,
                    'message' => 'Méthode HTTP non autorisée pour cette route.',
                ], 405);
            }
        });

        // ── 422 — Erreur de validation ─────────────────────────────────────
        $exceptions->render(function (ValidationException $e, Request $request) {
            if ($request->expectsJson() || $request->is('api/*')) {
                return response()->json([
                    'succes' => false,
                    'message' => 'Les données fournies sont invalides.',
                    'erreurs' => $e->errors(),
                ], 422);
            }
        });

        // ── 401 — Non authentifié (token manquant ou invalide) ─────────────
        $exceptions->render(function (AuthenticationException $e, Request $request) {
            if ($request->expectsJson() || $request->is('api/*')) {
                return response()->json([
                    'succes' => false,
                    'message' => 'Non authentifié. Veuillez vous connecter.',
                ], 401);
            }
        });

        // ── 403 — Accès refusé (rôle insuffisant) ──────────────────────────
        $exceptions->render(function (AuthorizationException $e, Request $request) {
            if ($request->expectsJson() || $request->is('api/*')) {
                return response()->json([
                    'succes' => false,
                    'message' => 'Accès refusé. Vous n\'avez pas les droits nécessaires.',
                ], 403);
            }
        });

        // ── 429 — Trop de requêtes (Rate Limiting) ─────────────────────────
        $exceptions->render(function (ThrottleRequestsException $e, Request $request) {
            if ($request->expectsJson() || $request->is('api/*')) {
                return response()->json([
                    'succes' => false,
                    'message' => 'Trop de requêtes. Veuillez réessayer dans quelques instants.',
                ], 429);
            }
        });

        // ── 500 — Erreur serveur interne ────────────────────────────────────
        // Laisse Laravel gérer par défaut, mais on peut personnaliser en prod
        $exceptions->render(function (Throwable $e, Request $request) {
            if (($request->expectsJson() || $request->is('api/*')) && app()->environment('production')) {
                return response()->json([
                    'succes' => false,
                    'message' => 'Une erreur serveur est survenue. Veuillez réessayer plus tard.',
                ], 500);
            }
        });

    })

    ->create();
