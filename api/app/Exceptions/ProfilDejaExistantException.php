<?php

// ============================================================
// CHEMIN : api/app/Exceptions/ProfilDejaExistantException.php
// ============================================================

namespace App\Exceptions;

use Exception;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ProfilDejaExistantException extends Exception
{
    /**
     * Render the exception as an HTTP response.
     *
     * @param  Request  $request
     * @return JsonResponse
     */
    public function render($request)
    {
        return response()->json([
            'succes' => false,   // ✅ CORRECTION : 'succes' au lieu de 'success'
            'message' => $this->getMessage() ?: 'Un profil médical existe déjà pour cet utilisateur.',
        ], 409);
    }
}
