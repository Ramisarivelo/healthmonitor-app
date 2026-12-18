<?php

namespace App\Exceptions;

use Exception;

/**
 * Exception levée quand une transition d'état illégale est tentée sur une Alerte.
 * Code HTTP : 422 Unprocessable Entity
 */
class TransitionStatutInvalideException extends Exception
{
    public function __construct(string $message = 'Transition de statut non autorisée.')
    {
        parent::__construct($message, 422);
    }
}
