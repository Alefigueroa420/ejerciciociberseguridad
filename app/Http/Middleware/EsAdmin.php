<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class EsAdmin
{
    /**
     * CORRECCIÓN: mismo problema de type-hint que UsuarioHabilitado.
     * Añadido ': Response' requerido por Laravel 12.
     */
    public function handle(Request $request, Closure $next): Response
    {
        if (!auth()->check() || !auth()->user()->hasRole('admin')) {
            abort(403, 'Acceso no autorizado.');
        }

        return $next($request);
    }
}
