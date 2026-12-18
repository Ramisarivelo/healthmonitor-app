<?php

namespace App\Exceptions;

use Exception;

/**
 * Exception levée quand les identifiants de connexion sont incorrects.
 * Code HTTP : 401 Unauthorized
 */
class IdentifiantsInvalidesException extends Exception
{
    public function __construct(string $message = 'Identifiants invalides.')
    {
        parent::__construct($message, 401);
    }
}
