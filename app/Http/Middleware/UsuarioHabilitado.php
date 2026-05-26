<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class UsuarioHabilitado
{
    /**
     * CORRECCIÓN 1: El documento original no tenía type-hint de retorno.
     * Laravel 12 requiere ': Response' en el handle().
     *
     * CORRECCIÓN 2: El documento no chequeaba si el usuario está
     * autenticado antes de llamar ->is_habilitado, lo que lanzaría
     * un error si por algún motivo el middleware se ejecuta sin auth.
     * Añadimos la guarda auth()->check().
     */
    public function handle(Request $request, Closure $next): Response
    {
        if (!auth()->check() || !auth()->user()->is_habilitado) {
            auth()->logout();
            $request->session()->invalidate();
            $request->session()->regenerateToken();

            return redirect('/login')
                ->withErrors(['email' => 'Usuario no habilitado para acceder al sistema.']);
        }

        return $next($request);
    }
}
