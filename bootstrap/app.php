<?php

/**
 * ============================================================
 * bootstrap/app.php  —  Laravel 12
 * ============================================================
 *
 * CORRECCIÓN CRÍTICA: En Laravel 11/12 el archivo app/Http/Kernel.php
 * fue ELIMINADO. Registrar middlewares en $routeMiddleware dentro de
 * Kernel.php (como indica el documento original) no tiene ningún
 * efecto: el archivo simplemente no existe.
 *
 * El registro correcto ahora se hace aquí, en withMiddleware().
 *
 * Cambios respecto al documento original:
 *  - Eliminadas referencias a Kernel.php
 *  - Los tres middlewares custom se registran con alias en withMiddleware()
 *  - EventServiceProvider ya no existe en L12; los eventos se registran
 *    directamente con Event::listen() o usando #[AsEventListener] (ver
 *    AppServiceProvider). Para simplicidad usamos el método clásico en
 *    AppServiceProvider.
 * ============================================================
 */

use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__ . '/../routes/web.php',
        commands: __DIR__ . '/../routes/console.php',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware) {
        /**
         * Registro de middlewares con alias — equivalente al antiguo
         * $routeMiddleware en Kernel.php.
         *
         * Ahora se usa en las rutas exactamente igual:
         *   Route::middleware(['auth', 'usuario.habilitado', 'otp.verificado'])
         */
        $middleware->alias([
            'usuario.habilitado' => \App\Http\Middleware\UsuarioHabilitado::class,
            'es.admin'           => \App\Http\Middleware\EsAdmin::class,
            'otp.verificado'     => \App\Http\Middleware\VerificarOtp::class,
        ]);
    })
    ->withExceptions(function (Exceptions $exceptions) {
        // Configuración de excepciones (dejar vacío para comportamiento por defecto)
    })
    ->create();
