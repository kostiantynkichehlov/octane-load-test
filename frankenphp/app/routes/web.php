<?php

use Illuminate\Support\Facades\Route;

Route::get('/', function () {
    return view('welcome');
});

Route::get('/sleep', function () {
    sleep(1);
    return response()->json([
        'server' => 'frankenphp',
        'slept'  => 1,
        'time'   => now()->toIso8601String(),
        'worker' => getmypid(),
    ]);
});
