<?php

namespace App\Providers;

use Illuminate\Support\Facades\Event;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    /**
     * ============================================================
     * CORRECCIÓN CRÍTICA: En Laravel 12 el EventServiceProvider
     * fue ELIMINADO del esqueleto base. El documento original
     * define $listen en ese provider dos veces (sección 9.3 y 3.6),
     * lo que en cualquier caso solo habría dejado activo el último
     * bloque asignado — el de OTP — borrando el listener del CSIRT.
     *
     * Solución: registrar TODOS los eventos aquí, en AppServiceProvider,
     * usando Event::listen(). Así ambos listeners conviven sin conflicto.
     * ============================================================
     */
    public function boot(): void
    {
        // ---------------------------------------------------------
        // Evento: incidente reportado → notificar al CSIRT
        // (sección 9.3 del documento original)
        // ---------------------------------------------------------
        Event::listen(
            \App\Events\IncidenteReportado::class,
            \App\Listeners\EnviarReporteAlCSIRT::class,
        );

        // ---------------------------------------------------------
        // Evento: login exitoso → generar y enviar código OTP
        // (sección 3.6 del documento original)
        // ---------------------------------------------------------
        Event::listen(
            \Illuminate\Auth\Events\Login::class,
            \App\Listeners\GenerarOtpAlLogin::class,
        );
    }
}
