<?php

namespace App\Listeners;

use App\Events\IncidenteReportado;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;

/**
 * Implementar ShouldQueue hace que el envío al CSIRT ocurra en
 * background (queue worker), evitando que el usuario espere la
 * respuesta HTTP/SMTP bloqueante en cada submit del formulario.
 * Requiere configurar QUEUE_CONNECTION en .env (p.ej. 'database').
 */
class EnviarReporteAlCSIRT implements ShouldQueue
{
    public function handle(IncidenteReportado $event): void
    {
        $incidente = $event->incidente;

        /**
         * CORRECCIÓN: el documento original ejecutaba AMBAS opciones
         * (correo Y API REST) simultáneamente e incondicionalmente,
         * lo que causaría doble reporte en producción.
         *
         * Solución: controlar el método con una variable de entorno
         * CSIRT_ENVIO_METODO='mail'|'api' en el .env.
         * Por defecto se usa correo.
         */
        $metodo = config('app.csirt_envio_metodo', env('CSIRT_ENVIO_METODO', 'mail'));

        if ($metodo === 'api') {
            $this->enviarPorApi($incidente);
        } else {
            $this->enviarPorCorreo($incidente);
        }
    }

    private function enviarPorCorreo($incidente): void
    {
        try {
            Mail::to('csirt@csirt.gob.cl')
                ->send(new \App\Mail\ReporteIncidenteMail($incidente));
        } catch (\Throwable $e) {
            Log::error('Error al enviar reporte CSIRT por correo: ' . $e->getMessage());
        }
    }

    private function enviarPorApi($incidente): void
    {
        try {
            Http::post('https://api.csirt.gob.cl/reportes', [
                'institucion' => $incidente->institucion,
                'encargado'   => $incidente->encargado_ciberseguridad,
                'area'        => $incidente->area_afectada,
                'nivel'       => $incidente->nivel_alerta,
                'fecha'       => $incidente->fecha_hora_incidente->toIso8601String(),
                'descripcion' => $incidente->descripcion,
            ]);
        } catch (\Throwable $e) {
            Log::error('Error al enviar reporte CSIRT por API: ' . $e->getMessage());
        }
    }

    /**
     * Si el job falla definitivamente, queda registrado en el log.
     */
    public function failed(IncidenteReportado $event, \Throwable $exception): void
    {
        Log::critical('Fallo permanente al reportar incidente al CSIRT: ' . $exception->getMessage());
    }
}
