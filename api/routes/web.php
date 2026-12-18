<?php

use Illuminate\Support\Facades\Route;

Route::get('/', fn () => response()->json(['service' => 'HealthMonitor API', 'health' => '/up']));
