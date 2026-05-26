<?php

namespace App\Listeners;

use App\Models\OtpCode;
use Carbon\Carbon;
use Illuminate\Auth\Events\Login;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;

class GenerarOtpAlLogin
{
    public function handle(Login $event): void
    {
        $user = $event->user;

        // Si el usuario no está habilitado, el middleware lo interceptará
        // después. No generamos OTP para evitar envío de correo en vano.
        if (!$user->is_habilitado) {
            return;
        }

        // Eliminar códigos anteriores no usados
        OtpCode::where('user_id', $user->id)->delete();

        // Generar código de 6 dígitos con relleno de ceros a la izquierda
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
        } catch (\Throwable $e) {
            // Si el correo falla, lo registramos pero NO rompemos el login.
            // El usuario podrá solicitar reenvío desde la pantalla OTP.
            Log::error('Error al enviar OTP a ' . $user->email . ': ' . $e->getMessage());
        }
    }
}
