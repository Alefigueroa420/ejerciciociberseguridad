<?php

namespace App\Mail;

use App\Models\Incidente;
use Illuminate\Bus\Queueable;
use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;
use Illuminate\Queue\SerializesModels;

/**
 * ============================================================
 * ReporteIncidenteMail — CÓDIGO GENERADO (FALTABA EN EL DOCUMENTO)
 * ============================================================
 * El listener EnviarReporteAlCSIRT llamaba a:
 *   new \App\Mail\ReporteIncidenteMail($incidente)
 * pero esta clase no estaba definida en ninguna parte del documento.
 * Sin ella, el sistema lanza ClassNotFoundException en producción.
 * ============================================================
 */
class ReporteIncidenteMail extends Mailable
{
    use Queueable, SerializesModels;

    public function __construct(
        public readonly Incidente $incidente
    ) {}

    public function envelope(): Envelope
    {
        return new Envelope(
            subject: '[CSIRT] Reporte de Incidente de Ciberseguridad - ' . $this->incidente->nivel_alerta,
        );
    }

    public function content(): Content
    {
        return new Content(
            view: 'emails.reporte-incidente',
            with: [
                'incidente' => $this->incidente,
            ],
        );
    }
}
