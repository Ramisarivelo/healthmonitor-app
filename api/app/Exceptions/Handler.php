<?php

// ============================================================
// CHEMIN : api/app/Exceptions/Handler.php
// ============================================================

namespace App\Exceptions;

use Illuminate\Auth\AuthenticationException;
use Illuminate\Database\Eloquent\ModelNotFoundException;
use Illuminate\Foundation\Exceptions\Handler as ExceptionHandler;
use Illuminate\Validation\ValidationException;
use Symfony\Component\HttpFoundation\Response;
use Symfony\Component\HttpKernel\Exception\MethodNotAllowedHttpException;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;
use Throwable;

class Handler extends ExceptionHandler
{
    protected $levels = [];

    protected $dontReport = [
        IdentifiantsInvalidesException::class,
        EmailNonVerifieException::class,
        CompteNonActifException::class,
        TokenInvalideException::class,
        OperationNonAutoriseeException::class,
        ProfilDejaExistantException::class,
        ProfilMedicalIntrouvableException::class,
        TransitionStatutInvalideException::class,
    ];

    protected $dontFlash = [
        'current_password',
        'password',
        'password_confirmation',
    ];

    public function register(): void
    {
        $this->reportable(function (Throwable $e) {
            // Logging personnalisé si besoin
        });
    }

    /**
     * ✅ CORRECTION : Gestion de TOUTES les exceptions métier en JSON
     *   - Élargir la condition pour inclure $request->expectsJson()
     *   - Ajouter ProfilDejaExistantException
     */
    public function render($request, Throwable $exception): Response
    {
        // ✅ Toutes les routes API ou requêtes attendent du JSON
        if ($request->is('api/*') || $request->expectsJson() || $request->header('Accept') === 'application/json') {

            // ── 1. Exceptions métier ─────────────────────────────────────────

            if ($exception instanceof ProfilMedicalIntrouvableException ||
                $exception instanceof ProfilDejaExistantException) {
                return response()->json([
                    'succes' => false,
                    'message' => $exception->getMessage(),
                ], $exception instanceof ProfilDejaExistantException ? 409 : 404);
            }

            if ($exception instanceof OperationNonAutoriseeException) {
                return response()->json([
                    'succes' => false,
                    'message' => $exception->getMessage(),
                ], 403);
            }

            if ($exception instanceof CompteNonActifException ||
                $exception instanceof IdentifiantsInvalidesException ||
                $exception instanceof TokenInvalideException ||
                $exception instanceof EmailNonVerifieException) {
                return response()->json([
                    'succes' => false,
                    'message' => $exception->getMessage(),
                ], 401);
            }

            if ($exception instanceof TransitionStatutInvalideException) {
                return response()->json([
                    'succes' => false,
                    'message' => $exception->getMessage(),
                ], 422);
            }

            // ── 2. Validation Laravel ──────────────────────────────────────

            if ($exception instanceof ValidationException) {
                return response()->json([
                    'succes' => false,
                    'message' => 'Les données fournies sont invalides.',
                    'erreurs' => $exception->errors(),
                ], 422);
            }

            // ── 3. Ressource non trouvée ──────────────────────────────────

            if ($exception instanceof ModelNotFoundException ||
                $exception instanceof NotFoundHttpException) {
                return response()->json([
                    'succes' => false,
                    'message' => 'Ressource introuvable.',
                ], 404);
            }

            // ── 4. Méthode HTTP non autorisée ─────────────────────────────

            if ($exception instanceof MethodNotAllowedHttpException) {
                return response()->json([
                    'succes' => false,
                    'message' => 'Méthode HTTP non autorisée pour cette route.',
                ], 405);
            }

            // ── 5. Token Sanctum manquant / invalide ──────────────────────

            if ($exception instanceof AuthenticationException) {
                return response()->json([
                    'succes' => false,
                    'message' => 'Non authentifié. Veuillez vous connecter.',
                ], 401);
            }

            // ── 6. Erreur serveur inattendue (500) ──────────────────────────

            $message = app()->environment('production')
                ? 'Une erreur serveur inattendue s\'est produite.'
                : $exception->getMessage();

            return response()->json([
                'succes' => false,
                'message' => $message,
                'debug' => app()->environment('local') ? [
                    'exception' => get_class($exception),
                    'file' => $exception->getFile(),
                    'line' => $exception->getLine(),
                ] : null,
            ], 500);
        }

        // Routes web → comportement standard
        return parent::render($request, $exception);
    }
}
