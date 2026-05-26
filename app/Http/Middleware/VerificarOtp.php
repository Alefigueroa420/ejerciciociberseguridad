<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class VerificarOtp
{
    /**
     * CORRECCIÓN: type-hint de retorno añadido para Laravel 12.
     *
     * Lógica adicional: si el usuario NO está autenticado, dejamos
     * pasar al middleware 'auth' que ya se encargará de redirigir
     * al login. Así evitamos un redirect a otp.show cuando el usuario
     * ni siquiera ha hecho login (loop de redirección en usuarios anónimos).
     */
    public function handle(Request $request, Closure $next): Response
    {
        if (auth()->check() && !session('otp_verified')) {
            return redirect()->route('otp.show');
        }

        return $next($request);
    }
}
