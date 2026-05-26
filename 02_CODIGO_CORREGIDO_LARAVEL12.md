# Código Corregido — Sistema CSIRT en Laravel 12
## Todos los fragmentos adaptados, con código faltante generado

---

## bootstrap/app.php — Registro de middlewares (reemplaza Kernel.php)

```php
<?php
// bootstrap/app.php

use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware) {
        // ✅ CORRECCIÓN ERROR 1: Registro de aliases de middleware en Laravel 12
        $middleware->alias([
            'usuario.habilitado' => \App\Http\Middleware\UsuarioHabilitado::class,
            'es.admin'           => \App\Http\Middleware\EsAdmin::class,
            'otp.verificado'     => \App\Http\Middleware\VerificarOtp::class,
        ]);
    })
    ->withExceptions(function (Exceptions $exceptions) {
        //
    })->create();
```

---

## app/Providers/AppServiceProvider.php — Registro de eventos (reemplaza EventServiceProvider)

```php
<?php
// app/Providers/AppServiceProvider.php

namespace App\Providers;

use Illuminate\Support\Facades\Event;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        //
    }

    public function boot(): void
    {
        // ✅ CORRECCIÓN ERRORES 2 y 3: Un solo lugar para todos los eventos
        Event::listen(
            \App\Events\IncidenteReportado::class,
            \App\Listeners\EnviarReporteAlCSIRT::class,
        );

        Event::listen(
            \Illuminate\Auth\Events\Login::class,
            \App\Listeners\GenerarOtpAlLogin::class,
        );
    }
}
```

---

## app/Models/Incidente.php — Modelo corregido con $fillable y $casts

```php
<?php
// app/Models/Incidente.php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Incidente extends Model
{
    use HasFactory;

    // ✅ CORRECCIÓN ERROR 4: $fillable obligatorio para Incidente::create()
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

    // Cast automático de fechas
    protected $casts = [
        'fecha_hora_incidente' => 'datetime',
        'fecha_hora_reporte'   => 'datetime',
    ];

    /**
     * Relación: un incidente pertenece a un usuario.
     */
    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
```

---

## app/Models/OtpCode.php — Modelo completo

```php
<?php
// app/Models/OtpCode.php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Carbon\Carbon;

class OtpCode extends Model
{
    use HasFactory;

    protected $fillable = ['user_id', 'code', 'expires_at'];

    protected $casts = [
        'expires_at' => 'datetime',
    ];

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    /**
     * Verifica si el código está expirado.
     */
    public function estaExpirado(): bool
    {
        return Carbon::now()->isAfter($this->expires_at);
    }
}
```

---

## app/Models/User.php — Modelo completo con is_habilitado y HasRoles

```php
<?php
// app/Models/User.php

namespace App\Models;

use Illuminate\Contracts\Auth\MustVerifyEmail;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Spatie\Permission\Traits\HasRoles;

class User extends Authenticatable
{
    use HasFactory, Notifiable, HasRoles;

    protected $fillable = [
        'name',
        'email',
        'password',
        'is_habilitado',
    ];

    protected $hidden = [
        'password',
        'remember_token',
    ];

    protected $casts = [
        'email_verified_at' => 'datetime',
        'password'          => 'hashed',
        'is_habilitado'     => 'boolean',
    ];
}
```

---

## app/Http/Middleware/UsuarioHabilitado.php — Con null-check corregido

```php
<?php
// app/Http/Middleware/UsuarioHabilitado.php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class UsuarioHabilitado
{
    public function handle(Request $request, Closure $next): Response
    {
        // ✅ CORRECCIÓN MENOR 1: Verificar autenticación antes de acceder a is_habilitado
        if (!auth()->check() || !auth()->user()->is_habilitado) {
            auth()->logout();
            return redirect('/login')
                ->withErrors(['email' => 'Usuario no habilitado para acceder al sistema.']);
        }

        return $next($request);
    }
}
```

---

## app/Http/Middleware/EsAdmin.php

```php
<?php
// app/Http/Middleware/EsAdmin.php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class EsAdmin
{
    public function handle(Request $request, Closure $next): Response
    {
        if (!auth()->check() || !auth()->user()->hasRole('admin')) {
            abort(403, 'Acceso no autorizado.');
        }

        return $next($request);
    }
}
```

---

## app/Http/Middleware/VerificarOtp.php

```php
<?php
// app/Http/Middleware/VerificarOtp.php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class VerificarOtp
{
    public function handle(Request $request, Closure $next): Response
    {
        if (auth()->check() && !session('otp_verified')) {
            return redirect()->route('otp.show');
        }

        return $next($request);
    }
}
```

---

## app/Http/Controllers/OtpController.php — Completo (generado, faltaba en el doc)

```php
<?php
// app/Http/Controllers/OtpController.php

namespace App\Http\Controllers;

use App\Models\OtpCode;
use Carbon\Carbon;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\Mail;

class OtpController extends Controller
{
    /**
     * Muestra el formulario de verificación OTP.
     */
    public function showOtpForm()
    {
        // Si ya verificó OTP, redirigir al dashboard
        if (session('otp_verified')) {
            return redirect()->intended('/dashboard');
        }

        return view('auth.otp-verify');
    }

    /**
     * Verifica el código OTP ingresado por el usuario.
     */
    public function verifyOtp(Request $request)
    {
        $request->validate([
            'otp' => 'required|string|size:6',
        ]);

        $user = Auth::user();

        $otp = OtpCode::where('user_id', $user->id)
            ->where('code', $request->otp)
            ->where('expires_at', '>', Carbon::now())
            ->first();

        if (!$otp) {
            return back()->withErrors(['otp' => 'El código ingresado es inválido o ha expirado.']);
        }

        // Eliminar el código ya utilizado (uso único)
        $otp->delete();

        // Marcar sesión como verificada con OTP
        session(['otp_verified' => true]);

        return redirect()->intended('/dashboard');
    }

    /**
     * Reenvía un nuevo código OTP al correo del usuario.
     */
    public function resendOtp()
    {
        $user = Auth::user();

        // Eliminar códigos previos del usuario
        OtpCode::where('user_id', $user->id)->delete();

        $code      = str_pad(random_int(0, 999999), 6, '0', STR_PAD_LEFT);
        $expiresAt = Carbon::now()->addMinutes(5);

        OtpCode::create([
            'user_id'    => $user->id,
            'code'       => $code,
            'expires_at' => $expiresAt,
        ]);

        Mail::send('emails.otp', ['code' => $code], function ($message) use ($user) {
            $message->to($user->email)
                ->subject('Código de verificación - Sistema CSIRT');
        });

        return back()->with('success', 'Se ha enviado un nuevo código a tu correo.');
    }

    /**
     * ✅ CORRECCIÓN ERROR 9: Logout integrado que limpia OTP sin conflicto con Breeze.
     * Breeze usa POST /logout — este método se llama desde rutas con nombre distinto.
     */
    public function logout()
    {
        session()->forget('otp_verified');
        Auth::logout();
        request()->session()->invalidate();
        request()->session()->regenerateToken();

        return redirect('/login');
    }
}
```

---

## app/Http/Controllers/IncidenteController.php — Completo

```php
<?php
// app/Http/Controllers/IncidenteController.php

namespace App\Http\Controllers;

use App\Events\IncidenteReportado;
use App\Models\Incidente;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;

class IncidenteController extends Controller
{
    public function index()
    {
        $incidentes = Incidente::where('user_id', Auth::id())
            ->orderByDesc('created_at')
            ->paginate(15);

        return view('incidentes.index', compact('incidentes'));
    }

    public function create()
    {
        return view('incidentes.create');
    }

    public function store(Request $request)
    {
        $validated = $request->validate([
            'institucion'              => 'required|string|max:255',
            'encargado_ciberseguridad' => 'required|string|max:255',
            'area_afectada'            => 'required|string|max:255',
            'nivel_alerta'             => 'required|in:crítico,alto,medio,bajo',
            'fecha_hora_incidente'     => 'required|date',
            'descripcion'              => 'nullable|string|max:2000',
        ]);

        $incidente = Incidente::create([
            ...$validated,
            'fecha_hora_reporte' => now(),
            'user_id'            => Auth::id(),
        ]);

        // Disparar evento → notifica al CSIRT
        event(new IncidenteReportado($incidente));

        return redirect()->route('incidentes.index')
            ->with('success', 'Incidente reportado correctamente al CSIRT.');
    }

    public function show(Incidente $incidente)
    {
        $this->authorize('view', $incidente); // Si se usa Policy
        return view('incidentes.show', compact('incidente'));
    }

    public function edit(Incidente $incidente)
    {
        return view('incidentes.edit', compact('incidente'));
    }

    public function update(Request $request, Incidente $incidente)
    {
        $validated = $request->validate([
            'descripcion' => 'nullable|string|max:2000',
        ]);

        $incidente->update($validated);

        return redirect()->route('incidentes.index')
            ->with('success', 'Incidente actualizado.');
    }

    public function destroy(Incidente $incidente)
    {
        $incidente->delete();

        return redirect()->route('incidentes.index')
            ->with('success', 'Incidente eliminado.');
    }
}
```

---

## app/Events/IncidenteReportado.php — Evento completo

```php
<?php
// app/Events/IncidenteReportado.php

namespace App\Events;

use App\Models\Incidente;
use Illuminate\Foundation\Events\Dispatchable;
use Illuminate\Queue\SerializesModels;

class IncidenteReportado
{
    use Dispatchable, SerializesModels;

    public function __construct(
        public readonly Incidente $incidente
    ) {}
}
```

---

## app/Listeners/EnviarReporteAlCSIRT.php — Corregido: Mail O API según config

```php
<?php
// app/Listeners/EnviarReporteAlCSIRT.php

namespace App\Listeners;

use App\Events\IncidenteReportado;
use App\Mail\ReporteIncidenteMail;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;

class EnviarReporteAlCSIRT
{
    /**
     * ✅ CORRECCIÓN ERROR 6: Se envía por Mail O por API, no ambos.
     * Controlar con CSIRT_ENVIO_MODO=mail|api en .env
     */
    public function handle(IncidenteReportado $event): void
    {
        $incidente = $event->incidente;
        $modo      = config('csirt.envio_modo', 'mail');

        try {
            if ($modo === 'api') {
                $this->enviarPorApi($incidente);
            } else {
                $this->enviarPorMail($incidente);
            }
        } catch (\Exception $e) {
            // Log del error sin detener la ejecución principal
            Log::error('Error al notificar al CSIRT: ' . $e->getMessage(), [
                'incidente_id' => $incidente->id,
            ]);
        }
    }

    private function enviarPorMail($incidente): void
    {
        Mail::to('csirt@seguridad.gob.cl')
            ->send(new ReporteIncidenteMail($incidente));
    }

    private function enviarPorApi($incidente): void
    {
        Http::timeout(10)
            ->post('https://api.csirt.gob.cl/reportes', [
                'institucion' => $incidente->institucion,
                'encargado'   => $incidente->encargado_ciberseguridad,
                'area'        => $incidente->area_afectada,
                'nivel'       => $incidente->nivel_alerta,
                'fecha'       => $incidente->fecha_hora_incidente,
            ]);
    }
}
```

---

## app/Listeners/GenerarOtpAlLogin.php — Completo

```php
<?php
// app/Listeners/GenerarOtpAlLogin.php

namespace App\Listeners;

use App\Models\OtpCode;
use Carbon\Carbon;
use Illuminate\Auth\Events\Login;
use Illuminate\Support\Facades\Mail;

class GenerarOtpAlLogin
{
    public function handle(Login $event): void
    {
        $user = $event->user;

        // Solo procesar usuarios habilitados
        if (!$user->is_habilitado) {
            return;
        }

        // Eliminar códigos previos
        OtpCode::where('user_id', $user->id)->delete();

        $code      = str_pad(random_int(0, 999999), 6, '0', STR_PAD_LEFT);
        $expiresAt = Carbon::now()->addMinutes(5);

        OtpCode::create([
            'user_id'    => $user->id,
            'code'       => $code,
            'expires_at' => $expiresAt,
        ]);

        Mail::send('emails.otp', ['code' => $code], function ($message) use ($user) {
            $message->to($user->email)
                ->subject('Código de verificación - Sistema CSIRT');
        });
    }
}
```

---

## app/Mail/ReporteIncidenteMail.php — Generado (faltaba completamente en el doc)

```php
<?php
// app/Mail/ReporteIncidenteMail.php

namespace App\Mail;

use App\Models\Incidente;
use Illuminate\Bus\Queueable;
use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;
use Illuminate\Queue\SerializesModels;

class ReporteIncidenteMail extends Mailable
{
    use Queueable, SerializesModels;

    public function __construct(
        public readonly Incidente $incidente
    ) {}

    public function envelope(): Envelope
    {
        return new Envelope(
            subject: 'Reporte de Incidente de Ciberseguridad - Art. 11 Ley de Ciberseguridad',
        );
    }

    public function content(): Content
    {
        return new Content(
            view: 'emails.reporte-incidente',
        );
    }
}
```

---

## database/seeders/RoleSeeder.php — Corregido con use Hash

```php
<?php
// database/seeders/RoleSeeder.php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Seeder;
// ✅ CORRECCIÓN ERROR 8: Hash debe importarse explícitamente
use Illuminate\Support\Facades\Hash;
use Spatie\Permission\Models\Role;

class RoleSeeder extends Seeder
{
    public function run(): void
    {
        // Limpiar caché de permisos de Spatie
        app()[\Spatie\Permission\PermissionRegistrar::class]->forgetCachedPermissions();

        // Crear roles (solo si no existen)
        $roleAdmin   = Role::firstOrCreate(['name' => 'admin']);
        $roleUsuario = Role::firstOrCreate(['name' => 'usuario']);

        // Crear usuario administrador
        $admin = User::firstOrCreate(
            ['email' => 'admin@sistema.cl'],
            [
                'name'          => 'Administrador',
                'password'      => Hash::make('admin123456'),
                'is_habilitado' => true,
            ]
        );
        $admin->assignRole('admin');

        // Crear usuario reportante de ejemplo
        $user = User::firstOrCreate(
            ['email' => 'reportante@sistema.cl'],
            [
                'name'          => 'Reportante',
                'password'      => Hash::make('reporte123456'),
                'is_habilitado' => true,
            ]
        );
        $user->assignRole('usuario');
    }
}
```

---

## routes/web.php — Rutas completas y sin conflictos

```php
<?php
// routes/web.php

use App\Http\Controllers\IncidenteController;
use App\Http\Controllers\OtpController;
use Illuminate\Support\Facades\Route;

// Rutas de autenticación de Breeze (login, register, etc.)
require __DIR__.'/auth.php';

// ─── Rutas OTP (sin middleware de OTP para evitar loop infinito) ──────────────
Route::middleware(['auth'])->group(function () {
    Route::get('/otp/verify',  [OtpController::class, 'showOtpForm'])->name('otp.show');
    Route::post('/otp/verify', [OtpController::class, 'verifyOtp'])->name('otp.verify');
    Route::get('/otp/resend',  [OtpController::class, 'resendOtp'])->name('otp.resend');
});

// ✅ CORRECCIÓN ERROR 9: Nombre distinto al logout de Breeze; usa POST con CSRF
Route::post('/otp/logout', [OtpController::class, 'logout'])->name('otp.logout')
    ->middleware('auth');

// ─── Rutas protegidas: usuarios habilitados con OTP verificado ────────────────
Route::middleware(['auth', 'usuario.habilitado', 'otp.verificado'])->group(function () {

    Route::get('/dashboard', function () {
        return view('dashboard');
    })->name('dashboard');

    Route::resource('incidentes', IncidenteController::class);
});

// ─── Rutas solo para administradores ─────────────────────────────────────────
Route::middleware(['auth', 'usuario.habilitado', 'es.admin', 'otp.verificado'])->group(function () {

    Route::get('/admin/usuarios', function () {
        return view('admin.usuarios');
    })->name('admin.usuarios');
});
```

---

## config/csirt.php — Archivo de configuración nuevo

```php
<?php
// config/csirt.php
// Agregar en .env: CSIRT_ENVIO_MODO=mail  (o: api)

return [
    /*
    |--------------------------------------------------------------------------
    | Modo de envío al CSIRT
    |--------------------------------------------------------------------------
    | 'mail' → envía por correo a csirt@seguridad.gob.cl
    | 'api'  → envía por HTTP POST a la API del CSIRT
    */
    'envio_modo' => env('CSIRT_ENVIO_MODO', 'mail'),

    'csirt_email' => env('CSIRT_EMAIL', 'csirt@seguridad.gob.cl'),

    'api_url' => env('CSIRT_API_URL', 'https://api.csirt.gob.cl/reportes'),
];
```

---

## Fragmentos de migraciones completas

### Migration: create_otp_codes_table

```php
<?php
// database/migrations/xxxx_create_otp_codes_table.php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('otp_codes', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->onDelete('cascade');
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
```

### Migration: add_is_habilitado_to_users_table

```php
<?php
// database/migrations/xxxx_add_is_habilitado_to_users_table.php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->boolean('is_habilitado')->default(false)->after('email');
        });
    }

    public function down(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->dropColumn('is_habilitado');
        });
    }
};
```

### Migration: create_incidentes_table

```php
<?php
// database/migrations/xxxx_create_incidentes_table.php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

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
            $table->foreignId('user_id')->constrained()->onDelete('cascade');
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('incidentes');
    }
};
```
