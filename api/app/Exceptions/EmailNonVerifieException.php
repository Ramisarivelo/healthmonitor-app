<?php

namespace App\Exceptions;

use Exception;

class EmailNonVerifieException extends Exception
{
    public function __construct(string $message = 'Email non vérifié.')
    {
        parent::__construct($message, 403);
    }
}
