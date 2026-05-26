<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Incidente extends Model
{
    use HasFactory;

    /**
     * CORRECCIÓN CRÍTICA: el documento original NO tenía $fillable.
     * Sin esto, Incidente::create([...]) en IncidenteController@store
     * lanza MassAssignmentException y el sistema no guarda nada.
     */
    protected $fillable = [
        'institucion',
        'encargado_ciberseguridad',
        'area_afectada',
        'nivel_alerta',
        'fecha_hora_incidente',
        'fecha_hora_reporte',
        'descripcion',
        'user_id',
    ];

    protected function casts(): array
    {
        return [
            'fecha_hora_incidente' => 'datetime',
            'fecha_hora_reporte'   => 'datetime',
        ];
    }

    /**
     * Relación: el incidente pertenece al usuario que lo reportó.
     */
    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
