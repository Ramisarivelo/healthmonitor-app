<?php

namespace App\Exceptions;

use Exception;

class CompteNonActifException extends Exception
{
    public function __construct(string $message = 'Compte non actif.')
    {
        parent::__construct($message, 403);
    }
}
