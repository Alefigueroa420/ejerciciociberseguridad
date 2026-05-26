<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * CORRECCIÓN: el documento original solo mostraba up() sin down().
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('incidentes', function (Blueprint $table) {
            $table->id();
            $table->string('institucion');
            $table->string('encargado_ciberseguridad');
            $table->string('area_afectada');
            $table->enum('nivel_alerta', ['crítico', 'alto', 'medio', 'bajo']);
            $table->dateTime('fecha_hora_incidente');
            $table->dateTime('fecha_hora_reporte');
            $table->text('descripcion')->nullable();

            // foreignId crea un BIGINT UNSIGNED con FK a users(id)
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();

            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('incidentes');
    }
};
