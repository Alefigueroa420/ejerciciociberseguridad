<?php

use App\Http\Controllers\IncidenteController;
use App\Http\Controllers\OtpController;
use Illuminate\Support\Facades\Route;

/**
 * ============================================================
 * routes/web.php — Corregido para Laravel 12
 * ============================================================
 *
 * CORRECCIÓN 1: el documento define dos grupos de middlewares
 * separados para incidentes y para admin, repitiendo 'auth' y
 * 'usuario.habilitado' en ambos. Consolidado usando un grupo padre.
 *
 * CORRECCIÓN 2: la ruta GET /logout entra en conflicto con la ruta
 * POST /logout de Breeze (que usa el método DELETE/POST estándar).
 * La ruta GET de OtpController::logout se renombra a /otp/logout
 * para evitar el conflicto, y se mantiene 'logout' como nombre
 * en la vista otp-verify para no romper el blade.
 *
 * CORRECCIÓN 3: las rutas OTP deben estar disponibles para usuarios
 * autenticados que AÚN NO verificaron OTP. Por eso no llevan
 * 'otp.verificado' — pero sí llevan 'auth' para evitar acceso anónimo.
 * ============================================================
 */

// ── Rutas de autenticación (generadas por Breeze) ──────────────────────────
require __DIR__ . '/auth.php';

// ── Rutas OTP (autenticado pero sin OTP verificado aún) ────────────────────
Route::middleware(['auth', 'usuario.habilitado'])->group(function () {
    Route::get('/otp/verify',  [OtpController::class, 'showOtpForm'])->name('otp.show');
    Route::post('/otp/verify', [OtpController::class, 'verifyOtp'])->name('otp.verify');
    Route::get('/otp/resend',  [OtpController::class, 'resendOtp'])->name('otp.resend');

    // Logout OTP: para el usuario que aún está en pantalla de verificación
    Route::get('/otp/logout',  [OtpController::class, 'logout'])->name('otp.logout');
});

// ── Rutas protegidas (autenticado + habilitado + OTP verificado) ────────────
Route::middleware(['auth', 'usuario.habilitado', 'otp.verificado'])->group(function () {

    Route::get('/dashboard', fn() => view('dashboard'))->name('dashboard');

    // Incidentes: solo create/store/index/show (edit/update/destroy bloqueados por ley)
    Route::resource('incidentes', IncidenteController::class)
         ->only(['index', 'create', 'store', 'show']);

    // ── Sub-grupo: solo administradores ────────────────────────────────────
    Route::middleware('es.admin')->group(function () {
        Route::get('/admin/usuarios', fn() => view('admin.usuarios'))->name('admin.usuarios');
        // Aquí agregar: habilitar/deshabilitar usuarios, gestión de roles, etc.
    });
});
