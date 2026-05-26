<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <title>Reporte de Incidente CSIRT</title>
    <style>
        body { font-family: Arial, sans-serif; color: #333; max-width: 600px; margin: 0 auto; padding: 20px; }
        .header { background: #1a3a6b; color: white; padding: 20px; border-radius: 6px 6px 0 0; }
        .content { border: 1px solid #ddd; border-top: none; padding: 20px; }
        .field { margin-bottom: 12px; }
        .label { font-weight: bold; color: #555; font-size: 12px; text-transform: uppercase; }
        .value { font-size: 15px; margin-top: 2px; }
        .nivel { display: inline-block; padding: 4px 12px; border-radius: 4px; font-weight: bold; }
        .nivel-crítico { background: #fee2e2; color: #dc2626; }
        .nivel-alto    { background: #fed7aa; color: #ea580c; }
        .nivel-medio   { background: #fef9c3; color: #ca8a04; }
        .nivel-bajo    { background: #dcfce7; color: #16a34a; }
        .footer { font-size: 11px; color: #999; margin-top: 20px; border-top: 1px solid #eee; padding-top: 10px; }
    </style>
</head>
<body>
    <div class="header">
        <h2 style="margin:0;">🛡️ Reporte de Incidente de Ciberseguridad</h2>
        <p style="margin:5px 0 0; opacity:0.8;">Artículo 11 - Ley de Ciberseguridad (Chile)</p>
    </div>
    <div class="content">
        <div class="field">
            <div class="label">Institución</div>
            <div class="value">{{ $incidente->institucion }}</div>
        </div>
        <div class="field">
            <div class="label">Encargado de Ciberseguridad</div>
            <div class="value">{{ $incidente->encargado_ciberseguridad }}</div>
        </div>
        <div class="field">
            <div class="label">Área Afectada</div>
            <div class="value">{{ $incidente->area_afectada }}</div>
        </div>
        <div class="field">
            <div class="label">Nivel de Alerta</div>
            <div class="value">
                <span class="nivel nivel-{{ $incidente->nivel_alerta }}">
                    {{ strtoupper($incidente->nivel_alerta) }}
                </span>
            </div>
        </div>
        <div class="field">
            <div class="label">Fecha y Hora del Incidente</div>
            <div class="value">{{ $incidente->fecha_hora_incidente->format('d/m/Y H:i') }}</div>
        </div>
        <div class="field">
            <div class="label">Fecha y Hora del Reporte</div>
            <div class="value">{{ $incidente->fecha_hora_reporte->format('d/m/Y H:i') }}</div>
        </div>
        @if($incidente->descripcion)
        <div class="field">
            <div class="label">Descripción</div>
            <div class="value">{{ $incidente->descripcion }}</div>
        </div>
        @endif
        <div class="field">
            <div class="label">Reportado por</div>
            <div class="value">{{ $incidente->user->name }} ({{ $incidente->user->email }})</div>
        </div>
    </div>
    <div class="footer">
        Este reporte fue generado automáticamente por el Sistema de Reporte de Incidentes CSIRT.
        ID del reporte: #{{ $incidente->id }}
    </div>
</body>
</html>
