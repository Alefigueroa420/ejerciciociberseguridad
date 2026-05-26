<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * CORRECCIÓN: el documento original solo mostraba up() sin down().
 * Además la sección 13.1 describe vagamente los campos sin mostrar
 * el Schema Builder real — se usa el código de la sección 3.1 que
 * sí estaba completo.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('otp_codes', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();

            // CORRECCIÓN: el doc usaba string('code', 6). En MySQL, VARCHAR(6)
            // permite letras. Para garantizar solo dígitos, validamos en el
            // controlador con regex:/^\d{6}$/ y guardamos como string para
            // preservar el cero inicial (ej: "007432").
            $table->string('code', 6);

            $table->timestamp('expires_at');
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('otp_codes');
    }
};
