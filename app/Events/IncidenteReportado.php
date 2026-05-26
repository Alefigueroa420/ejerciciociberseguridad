<?php

namespace App\Events;

use App\Models\Incidente;
use Illuminate\Broadcasting\InteractsWithSockets;
use Illuminate\Foundation\Events\Dispatchable;
use Illuminate\Queue\SerializesModels;

class IncidenteReportado
{
    use Dispatchable, InteractsWithSockets, SerializesModels;

    /**
     * CORRECCIÓN: el documento mostraba solo el constructor y la
     * propiedad $incidente dentro de la clase, omitiendo el namespace,
     * los use statements y la declaración completa de la clase.
     */
    public function __construct(
        public readonly Incidente $incidente
    ) {}
}
