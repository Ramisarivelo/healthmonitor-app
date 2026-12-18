<?php

namespace App\Exceptions;

use Exception;
use Illuminate\Http\JsonResponse;

/**
 * Exception levée quand un token de réinitialisation est invalide ou expiré.
 * Code HTTP : 422 Unprocessable Entity
 */
class TokenInvalideException extends Exception
{
    public function __construct(string $message = 'Token invalide ou expiré.')
    {
        parent::__construct($message, 422);
    }

    /**
     * ✅ CORRECTION BUG-BE-11 : Render JSON pour Flutter.
     */
    public function render($request): JsonResponse
    {
        return response()->json([
            'success' => false,
            'message' => $this->getMessage(),
        ], 422);
    }
}
