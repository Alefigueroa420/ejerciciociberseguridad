<?php

namespace App\Http\Controllers;

use App\Models\OtpCode;
use Carbon\Carbon;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;

/**
 * ============================================================
 * OtpController — CÓDIGO GENERADO (FALTABA EN EL DOCUMENTO)
 * ============================================================
 * El documento original (sección 13.3) describía este controlador
 * únicamente en prosa: "Maneja la verificación del código, reenvío
 * y logout." El código real no estaba escrito.
 *
 * Este archivo es la implementación completa y correcta.
 * ============================================================
 */
class OtpController extends Controller
{
    /**
     * Muestra el formulario de ingreso del código OTP.
     * Ruta: GET /otp/verify  →  otp.show
     */
    public function showOtpForm()
    {
        // Si ya verificó el OTP en esta sesión, redirigir al dashboard
        if (session('otp_verified')) {
            return redirect()->route('dashboard');
        }

        return view('auth.otp-verify');
    }

    /**
     * Valida el código OTP ingresado por el usuario.
     * Ruta: POST /otp/verify  →  otp.verify
     */
    public function verifyOtp(Request $request)
    {
        $request->validate([
            'otp' => ['required', 'string', 'size:6', 'regex:/^\d{6}$/'],
        ], [
            'otp.size'  => 'El código debe tener exactamente 6 dígitos.',
            'otp.regex' => 'El código solo puede contener números.',
        ]);

        $user = Auth::user();

        if (!$user) {
            return redirect()->route('login');
        }

        $otp = OtpCode::where('user_id', $user->id)
            ->where('code', $request->otp)
            ->where('expires_at', '>', Carbon::now())
            ->first();

        if (!$otp) {
            return back()->withErrors([
                'otp' => 'El código ingresado es inválido o ha expirado. Solicite uno nuevo.',
            ]);
        }

        // Consumir el código (eliminar para que no pueda reutilizarse)
        $otp->delete();

        // Marcar la sesión como verificada con OTP
        session(['otp_verified' => true]);

        return redirect()->intended(route('dashboard'));
    }

    /**
     * Genera y envía un nuevo código OTP al correo del usuario.
     * Ruta: GET /otp/resend  →  otp.resend
     */
    public function resendOtp()
    {
        $user = Auth::user();

        if (!$user) {
            return redirect()->route('login');
        }

        // Eliminar códigos anteriores
        OtpCode::where('user_id', $user->id)->delete();

        $code      = str_pad(random_int(0, 999999), 6, '0', STR_PAD_LEFT);
        $expiresAt = Carbon::now()->addMinutes(5);

        OtpCode::create([
            'user_id'    => $user->id,
            'code'       => $code,
            'expires_at' => $expiresAt,
        ]);

        try {
            Mail::send('emails.otp', ['code' => $code], function ($message) use ($user) {
                $message->to($user->email)
                        ->subject('Código de verificación - Sistema CSIRT');
            });

            return back()->with('success', 'Se ha enviado un nuevo código a ' . $user->email . '.');
        } catch (\Throwable $e) {
            Log::error('Error al reenviar OTP: ' . $e->getMessage());

            return back()->withErrors([
                'otp' => 'No se pudo enviar el correo. Intente nuevamente en unos momentos.',
            ]);
        }
    }

    /**
     * Cierra la sesión del usuario y limpia el flag OTP.
     * Ruta: GET /logout  →  logout
     *
     * NOTA: Breeze ya define su propia ruta POST /logout. Esta ruta
     * GET es complementaria para el link "Salir" de la vista OTP,
     * donde el usuario aún no completó la verificación y no puede
     * acceder al botón de logout normal del dashboard.
     */
    public function logout(Request $request)
    {
        Auth::logout();
        $request->session()->forget('otp_verified');
        $request->session()->invalidate();
        $request->session()->regenerateToken();

        return redirect()->route('login');
    }
}
