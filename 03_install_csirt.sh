#!/usr/bin/env bash
# =============================================================================
# install_csirt.sh
# Script de instalación automatizada del Sistema de Reporte CSIRT
# Compatible con Laravel 12 | PHP 8.2+
#
# Uso:
#   chmod +x install_csirt.sh
#   ./install_csirt.sh
#
# Requisitos previos en el sistema:
#   - PHP 8.2+
#   - Composer
#   - MySQL / MariaDB corriendo
#   - Node.js + npm
# =============================================================================

set -e  # Detener ante cualquier error
set -u  # Tratar variables no declaradas como error

# ─── Colores para output ──────────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # Sin color

ok()   { echo -e "${GREEN}✅ $1${NC}"; }
info() { echo -e "${BLUE}ℹ️  $1${NC}"; }
warn() { echo -e "${YELLOW}⚠️  $1${NC}"; }
fail() { echo -e "${RED}❌ $1${NC}"; exit 1; }

echo ""
echo -e "${BLUE}╔══════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║   Sistema de Reporte CSIRT — Instalador Laravel 12   ║${NC}"
echo -e "${BLUE}╚══════════════════════════════════════════════════════╝${NC}"
echo ""

# ─── PASO 0: Verificar dependencias del sistema ───────────────────────────────
info "Verificando dependencias del sistema..."

command -v php      >/dev/null 2>&1 || fail "PHP no encontrado. Instalar PHP 8.2+"
command -v composer >/dev/null 2>&1 || fail "Composer no encontrado."
command -v node     >/dev/null 2>&1 || fail "Node.js no encontrado."
command -v npm      >/dev/null 2>&1 || fail "npm no encontrado."
command -v mysql    >/dev/null 2>&1 || fail "mysql CLI no encontrado."

PHP_VERSION=$(php -r "echo PHP_MAJOR_VERSION.'.'.PHP_MINOR_VERSION;")
info "PHP version: $PHP_VERSION"

ok "Todas las dependencias presentes."

# ─── PASO 1: Variables de configuración ──────────────────────────────────────
echo ""
info "Configuración de la base de datos"
echo -n "  Nombre del proyecto [sistema-reporte-csirt]: "
read -r PROJECT_NAME
PROJECT_NAME="${PROJECT_NAME:-sistema-reporte-csirt}"

echo -n "  DB Host [127.0.0.1]: "
read -r DB_HOST
DB_HOST="${DB_HOST:-127.0.0.1}"

echo -n "  DB Puerto [3306]: "
read -r DB_PORT
DB_PORT="${DB_PORT:-3306}"

echo -n "  DB Nombre [sistema_csirt]: "
read -r DB_DATABASE
DB_DATABASE="${DB_DATABASE:-sistema_csirt}"

echo -n "  DB Usuario [root]: "
read -r DB_USERNAME
DB_USERNAME="${DB_USERNAME:-root}"

echo -n "  DB Contraseña: "
read -rs DB_PASSWORD
echo ""

echo ""
info "Configuración de correo (SMTP)"
echo -n "  SMTP Host [smtp.gmail.com]: "
read -r MAIL_HOST
MAIL_HOST="${MAIL_HOST:-smtp.gmail.com}"

echo -n "  SMTP Puerto [587]: "
read -r MAIL_PORT
MAIL_PORT="${MAIL_PORT:-587}"

echo -n "  SMTP Usuario (tu correo): "
read -r MAIL_USERNAME

echo -n "  SMTP Contraseña de app: "
read -rs MAIL_PASSWORD
echo ""

echo -n "  Modo de envío al CSIRT (mail|api) [mail]: "
read -r CSIRT_MODO
CSIRT_MODO="${CSIRT_MODO:-mail}"

# ─── PASO 2: Crear el proyecto Laravel ───────────────────────────────────────
echo ""
info "Creando proyecto Laravel 12..."

if [ -d "$PROJECT_NAME" ]; then
    warn "El directorio '$PROJECT_NAME' ya existe. Se continuará dentro de él."
else
    composer create-project laravel/laravel "$PROJECT_NAME" --prefer-dist --quiet
    ok "Proyecto creado en ./$PROJECT_NAME"
fi

cd "$PROJECT_NAME"

# ─── PASO 3: Configurar .env ──────────────────────────────────────────────────
info "Configurando archivo .env..."

cp .env.example .env 2>/dev/null || true

# Función para reemplazar valor en .env
set_env() {
    local key="$1"
    local value="$2"
    if grep -q "^${key}=" .env; then
        sed -i "s|^${key}=.*|${key}=${value}|" .env
    else
        echo "${key}=${value}" >> .env
    fi
}

set_env "DB_CONNECTION"    "mysql"
set_env "DB_HOST"          "$DB_HOST"
set_env "DB_PORT"          "$DB_PORT"
set_env "DB_DATABASE"      "$DB_DATABASE"
set_env "DB_USERNAME"      "$DB_USERNAME"
set_env "DB_PASSWORD"      "$DB_PASSWORD"
set_env "MAIL_MAILER"      "smtp"
set_env "MAIL_HOST"        "$MAIL_HOST"
set_env "MAIL_PORT"        "$MAIL_PORT"
set_env "MAIL_USERNAME"    "$MAIL_USERNAME"
set_env "MAIL_PASSWORD"    "$MAIL_PASSWORD"
set_env "MAIL_ENCRYPTION"  "tls"
set_env "MAIL_FROM_ADDRESS" "$MAIL_USERNAME"
set_env "MAIL_FROM_NAME"   "\"Sistema CSIRT\""
set_env "CSIRT_ENVIO_MODO" "$CSIRT_MODO"
set_env "CSIRT_EMAIL"      "csirt@seguridad.gob.cl"
set_env "CSIRT_API_URL"    "https://api.csirt.gob.cl/reportes"

php artisan key:generate --quiet
ok ".env configurado."

# ─── PASO 4: Crear base de datos si no existe ─────────────────────────────────
info "Verificando base de datos '$DB_DATABASE'..."
mysql -h "$DB_HOST" -P "$DB_PORT" -u "$DB_USERNAME" -p"$DB_PASSWORD" \
    -e "CREATE DATABASE IF NOT EXISTS \`${DB_DATABASE}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;" \
    2>/dev/null && ok "Base de datos lista." || warn "No se pudo crear la DB automáticamente. Créala manualmente."

# ─── PASO 5: Instalar Laravel Breeze ─────────────────────────────────────────
info "Instalando Laravel Breeze..."
composer require laravel/breeze --dev --quiet
php artisan breeze:install blade --quiet 2>/dev/null || php artisan breeze:install --quiet
ok "Breeze instalado."

# ─── PASO 6: Instalar Spatie Laravel Permission ───────────────────────────────
info "Instalando Spatie Laravel Permission..."
composer require spatie/laravel-permission --quiet
php artisan vendor:publish \
    --provider="Spatie\Permission\PermissionServiceProvider" \
    --quiet
ok "Spatie instalado."

# ─── PASO 7: Instalar dependencias npm ───────────────────────────────────────
info "Instalando dependencias npm..."
npm install --silent
npm run build
ok "Assets compilados."

# ─── PASO 8: Crear migrations ────────────────────────────────────────────────
info "Creando migraciones..."

# Migration: is_habilitado
php artisan make:migration add_is_habilitado_to_users_table --quiet
MIGRATION_HABILITADO=$(ls database/migrations | grep "add_is_habilitado_to_users_table" | tail -1)

cat > "database/migrations/${MIGRATION_HABILITADO}" << 'PHPEOF'
<?php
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
PHPEOF

# Migration: incidentes
php artisan make:migration create_incidentes_table --quiet
MIGRATION_INCIDENTES=$(ls database/migrations | grep "create_incidentes_table" | tail -1)

cat > "database/migrations/${MIGRATION_INCIDENTES}" << 'PHPEOF'
<?php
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
PHPEOF

# Migration: otp_codes
php artisan make:migration create_otp_codes_table --quiet
MIGRATION_OTP=$(ls database/migrations | grep "create_otp_codes_table" | tail -1)

cat > "database/migrations/${MIGRATION_OTP}" << 'PHPEOF'
<?php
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
PHPEOF

ok "Migraciones creadas."

# ─── PASO 9: Crear modelos ────────────────────────────────────────────────────
info "Creando modelos..."

cat > app/Models/Incidente.php << 'PHPEOF'
<?php
namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Incidente extends Model
{
    use HasFactory;

    protected $fillable = [
        'institucion', 'encargado_ciberseguridad', 'area_afectada',
        'nivel_alerta', 'fecha_hora_incidente', 'fecha_hora_reporte',
        'descripcion', 'user_id',
    ];

    protected $casts = [
        'fecha_hora_incidente' => 'datetime',
        'fecha_hora_reporte'   => 'datetime',
    ];

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
PHPEOF

cat > app/Models/OtpCode.php << 'PHPEOF'
<?php
namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Carbon\Carbon;

class OtpCode extends Model
{
    use HasFactory;

    protected $fillable = ['user_id', 'code', 'expires_at'];

    protected $casts = ['expires_at' => 'datetime'];

    public function estaExpirado(): bool
    {
        return Carbon::now()->isAfter($this->expires_at);
    }
}
PHPEOF

# Actualizar User.php con HasRoles e is_habilitado
cat > app/Models/User.php << 'PHPEOF'
<?php
namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Spatie\Permission\Traits\HasRoles;

class User extends Authenticatable
{
    use HasFactory, Notifiable, HasRoles;

    protected $fillable = ['name', 'email', 'password', 'is_habilitado'];

    protected $hidden = ['password', 'remember_token'];

    protected $casts = [
        'email_verified_at' => 'datetime',
        'password'          => 'hashed',
        'is_habilitado'     => 'boolean',
    ];
}
PHPEOF

ok "Modelos creados/actualizados."

# ─── PASO 10: Crear middlewares ───────────────────────────────────────────────
info "Creando middlewares..."

cat > app/Http/Middleware/UsuarioHabilitado.php << 'PHPEOF'
<?php
namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class UsuarioHabilitado
{
    public function handle(Request $request, Closure $next): Response
    {
        if (!auth()->check() || !auth()->user()->is_habilitado) {
            auth()->logout();
            return redirect('/login')
                ->withErrors(['email' => 'Usuario no habilitado para acceder al sistema.']);
        }
        return $next($request);
    }
}
PHPEOF

cat > app/Http/Middleware/EsAdmin.php << 'PHPEOF'
<?php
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
PHPEOF

cat > app/Http/Middleware/VerificarOtp.php << 'PHPEOF'
<?php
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
PHPEOF

ok "Middlewares creados."

# ─── PASO 11: Registrar middlewares en bootstrap/app.php ─────────────────────
info "Registrando middlewares en bootstrap/app.php..."

# Insertar alias de middleware en bootstrap/app.php
# Busca "->withMiddleware" y agrega aliases
python3 - << 'PYEOF'
import re

with open('bootstrap/app.php', 'r') as f:
    content = f.read()

alias_block = """->withMiddleware(function (Middleware $middleware) {
        $middleware->alias([
            'usuario.habilitado' => \\App\\Http\\Middleware\\UsuarioHabilitado::class,
            'es.admin'           => \\App\\Http\\Middleware\\EsAdmin::class,
            'otp.verificado'     => \\App\\Http\\Middleware\\VerificarOtp::class,
        ]);
    })"""

# Reemplazar bloque ->withMiddleware vacío
content = re.sub(
    r'->withMiddleware\(function \(Middleware \$middleware\) \{[^}]*\}\)',
    alias_block,
    content
)

# Asegurar que Middleware está importado
if 'use Illuminate\\Foundation\\Configuration\\Middleware;' not in content:
    content = content.replace(
        'use Illuminate\\Foundation\\Configuration\\Exceptions;',
        'use Illuminate\\Foundation\\Configuration\\Exceptions;\nuse Illuminate\\Foundation\\Configuration\\Middleware;'
    )

with open('bootstrap/app.php', 'w') as f:
    f.write(content)

print("OK")
PYEOF

ok "bootstrap/app.php actualizado."

# ─── PASO 12: Crear Evento, Listeners, Controladores ─────────────────────────
info "Creando eventos y listeners..."

mkdir -p app/Events app/Listeners app/Mail

cat > app/Events/IncidenteReportado.php << 'PHPEOF'
<?php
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
PHPEOF

cat > app/Listeners/GenerarOtpAlLogin.php << 'PHPEOF'
<?php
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

        if (!$user->is_habilitado) {
            return;
        }

        OtpCode::where('user_id', $user->id)->delete();

        $code      = str_pad(random_int(0, 999999), 6, '0', STR_PAD_LEFT);
        $expiresAt = Carbon::now()->addMinutes(5);

        OtpCode::create([
            'user_id'    => $user->id,
            'code'       => $code,
            'expires_at' => $expiresAt,
        ]);

        Mail::send('emails.otp', ['code' => $code], function ($m) use ($user) {
            $m->to($user->email)->subject('Código de verificación - Sistema CSIRT');
        });
    }
}
PHPEOF

cat > app/Listeners/EnviarReporteAlCSIRT.php << 'PHPEOF'
<?php
namespace App\Listeners;

use App\Events\IncidenteReportado;
use App\Mail\ReporteIncidenteMail;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;

class EnviarReporteAlCSIRT
{
    public function handle(IncidenteReportado $event): void
    {
        $incidente = $event->incidente;
        $modo      = config('csirt.envio_modo', 'mail');

        try {
            if ($modo === 'api') {
                Http::timeout(10)->post(config('csirt.api_url'), [
                    'institucion' => $incidente->institucion,
                    'encargado'   => $incidente->encargado_ciberseguridad,
                    'area'        => $incidente->area_afectada,
                    'nivel'       => $incidente->nivel_alerta,
                    'fecha'       => $incidente->fecha_hora_incidente,
                ]);
            } else {
                Mail::to(config('csirt.csirt_email'))
                    ->send(new ReporteIncidenteMail($incidente));
            }
        } catch (\Exception $e) {
            Log::error('Error al notificar al CSIRT: ' . $e->getMessage(), [
                'incidente_id' => $incidente->id,
            ]);
        }
    }
}
PHPEOF

cat > app/Mail/ReporteIncidenteMail.php << 'PHPEOF'
<?php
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
        return new Content(view: 'emails.reporte-incidente');
    }
}
PHPEOF

ok "Eventos, listeners y mail creados."

# ─── PASO 13: Crear Controladores ────────────────────────────────────────────
info "Creando controladores..."

cat > app/Http/Controllers/OtpController.php << 'PHPEOF'
<?php
namespace App\Http\Controllers;

use App\Models\OtpCode;
use Carbon\Carbon;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\Mail;

class OtpController extends Controller
{
    public function showOtpForm()
    {
        if (session('otp_verified')) {
            return redirect()->intended('/dashboard');
        }
        return view('auth.otp-verify');
    }

    public function verifyOtp(Request $request)
    {
        $request->validate(['otp' => 'required|string|size:6']);

        $user = Auth::user();
        $otp  = OtpCode::where('user_id', $user->id)
            ->where('code', $request->otp)
            ->where('expires_at', '>', Carbon::now())
            ->first();

        if (!$otp) {
            return back()->withErrors(['otp' => 'El código ingresado es inválido o ha expirado.']);
        }

        $otp->delete();
        session(['otp_verified' => true]);

        return redirect()->intended('/dashboard');
    }

    public function resendOtp()
    {
        $user = Auth::user();
        OtpCode::where('user_id', $user->id)->delete();

        $code      = str_pad(random_int(0, 999999), 6, '0', STR_PAD_LEFT);
        $expiresAt = Carbon::now()->addMinutes(5);

        OtpCode::create(['user_id' => $user->id, 'code' => $code, 'expires_at' => $expiresAt]);

        Mail::send('emails.otp', ['code' => $code], function ($m) use ($user) {
            $m->to($user->email)->subject('Código de verificación - Sistema CSIRT');
        });

        return back()->with('success', 'Se ha enviado un nuevo código a tu correo.');
    }

    public function logout()
    {
        session()->forget('otp_verified');
        Auth::logout();
        request()->session()->invalidate();
        request()->session()->regenerateToken();
        return redirect('/login');
    }
}
PHPEOF

cat > app/Http/Controllers/IncidenteController.php << 'PHPEOF'
<?php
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
            ->orderByDesc('created_at')->paginate(15);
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

        event(new IncidenteReportado($incidente));

        return redirect()->route('incidentes.index')
            ->with('success', 'Incidente reportado correctamente al CSIRT.');
    }

    public function show(Incidente $incidente)
    {
        return view('incidentes.show', compact('incidente'));
    }

    public function edit(Incidente $incidente)
    {
        return view('incidentes.edit', compact('incidente'));
    }

    public function update(Request $request, Incidente $incidente)
    {
        $incidente->update($request->validate(['descripcion' => 'nullable|string|max:2000']));
        return redirect()->route('incidentes.index')->with('success', 'Incidente actualizado.');
    }

    public function destroy(Incidente $incidente)
    {
        $incidente->delete();
        return redirect()->route('incidentes.index')->with('success', 'Incidente eliminado.');
    }
}
PHPEOF

ok "Controladores creados."

# ─── PASO 14: Registrar eventos en AppServiceProvider ────────────────────────
info "Registrando eventos en AppServiceProvider..."

cat > app/Providers/AppServiceProvider.php << 'PHPEOF'
<?php
namespace App\Providers;

use Illuminate\Support\Facades\Event;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void {}

    public function boot(): void
    {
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
PHPEOF

ok "Eventos registrados."

# ─── PASO 15: Crear archivo de configuración CSIRT ───────────────────────────
info "Creando config/csirt.php..."

cat > config/csirt.php << 'PHPEOF'
<?php
return [
    'envio_modo'  => env('CSIRT_ENVIO_MODO', 'mail'),
    'csirt_email' => env('CSIRT_EMAIL', 'csirt@seguridad.gob.cl'),
    'api_url'     => env('CSIRT_API_URL', 'https://api.csirt.gob.cl/reportes'),
];
PHPEOF

ok "config/csirt.php creado."

# ─── PASO 16: Crear rutas ─────────────────────────────────────────────────────
info "Generando routes/web.php..."

cat > routes/web.php << 'PHPEOF'
<?php
use App\Http\Controllers\IncidenteController;
use App\Http\Controllers\OtpController;
use Illuminate\Support\Facades\Route;

require __DIR__.'/auth.php';

// ── Rutas OTP (solo auth, sin otp.verificado para evitar loop) ────────────────
Route::middleware(['auth'])->group(function () {
    Route::get('/otp/verify',  [OtpController::class, 'showOtpForm'])->name('otp.show');
    Route::post('/otp/verify', [OtpController::class, 'verifyOtp'])->name('otp.verify');
    Route::get('/otp/resend',  [OtpController::class, 'resendOtp'])->name('otp.resend');
});

Route::post('/otp/logout', [OtpController::class, 'logout'])
    ->name('otp.logout')->middleware('auth');

// ── Rutas protegidas ──────────────────────────────────────────────────────────
Route::middleware(['auth', 'usuario.habilitado', 'otp.verificado'])->group(function () {
    Route::get('/dashboard', fn() => view('dashboard'))->name('dashboard');
    Route::resource('incidentes', IncidenteController::class);
});

// ── Rutas de administración ───────────────────────────────────────────────────
Route::middleware(['auth', 'usuario.habilitado', 'es.admin', 'otp.verificado'])->group(function () {
    Route::get('/admin/usuarios', fn() => view('admin.usuarios'))->name('admin.usuarios');
});
PHPEOF

ok "routes/web.php generado."

# ─── PASO 17: Crear vistas mínimas ───────────────────────────────────────────
info "Creando vistas..."

mkdir -p resources/views/incidentes
mkdir -p resources/views/emails
mkdir -p resources/views/auth

cat > resources/views/auth/otp-verify.blade.php << 'BLADEEOF'
@extends('layouts.app')

@section('content')
<div class="container" style="max-width:500px;margin-top:50px;">
    <h3 class="text-center">Verificación de dos factores</h3>
    <p class="text-center">Se ha enviado un código de 6 dígitos a tu correo electrónico.</p>

    @if ($errors->any())
        <div class="alert alert-danger">
            @foreach ($errors->all() as $error) {{ $error }} @endforeach
        </div>
    @endif

    @if (session('success'))
        <div class="alert alert-success">{{ session('success') }}</div>
    @endif

    <form method="POST" action="{{ route('otp.verify') }}">
        @csrf
        <div class="mb-3">
            <label for="otp">Código de verificación</label>
            <input type="text" name="otp" id="otp" class="form-control"
                   placeholder="Ingresa el código de 6 dígitos" required autofocus
                   maxlength="6" pattern="[0-9]{6}">
        </div>
        <button type="submit" class="btn btn-primary w-100">Verificar</button>
    </form>

    <div class="mt-3 text-center">
        <a href="{{ route('otp.resend') }}" class="text-decoration-none">Reenviar código</a>
        <br>
        <form method="POST" action="{{ route('otp.logout') }}" style="display:inline;">
            @csrf
            <button type="submit" class="btn btn-link text-danger small p-0">Salir</button>
        </form>
    </div>
</div>
@endsection
BLADEEOF

cat > resources/views/emails/otp.blade.php << 'BLADEEOF'
<!DOCTYPE html>
<html>
<head><title>Código de verificación</title></head>
<body>
    <h2>Tu código de verificación</h2>
    <p>Para completar el acceso al Sistema de Reporte CSIRT, utiliza el siguiente código:</p>
    <h1 style="font-size:32px;letter-spacing:5px;background:#f0f0f0;padding:10px;text-align:center;">
        {{ $code }}
    </h1>
    <p>Este código expirará en <strong>5 minutos</strong>.</p>
    <p>Si no solicitaste este código, ignora este mensaje.</p>
</body>
</html>
BLADEEOF

cat > resources/views/emails/reporte-incidente.blade.php << 'BLADEEOF'
<!DOCTYPE html>
<html>
<head><title>Reporte de Incidente CSIRT</title></head>
<body>
    <h2>Reporte de Incidente de Ciberseguridad</h2>
    <p><strong>Artículo 11 - Ley de Ciberseguridad (Chile)</strong></p>
    <table border="1" cellpadding="8" style="border-collapse:collapse;">
        <tr><th>Institución</th><td>{{ $incidente->institucion }}</td></tr>
        <tr><th>Encargado de ciberseguridad</th><td>{{ $incidente->encargado_ciberseguridad }}</td></tr>
        <tr><th>Área afectada</th><td>{{ $incidente->area_afectada }}</td></tr>
        <tr><th>Nivel de alerta</th><td>{{ strtoupper($incidente->nivel_alerta) }}</td></tr>
        <tr><th>Fecha del incidente</th><td>{{ $incidente->fecha_hora_incidente }}</td></tr>
        <tr><th>Fecha del reporte</th><td>{{ $incidente->fecha_hora_reporte }}</td></tr>
        <tr><th>Descripción</th><td>{{ $incidente->descripcion ?? 'Sin descripción' }}</td></tr>
    </table>
    <p>Reportado por el usuario ID: {{ $incidente->user_id }}</p>
</body>
</html>
BLADEEOF

cat > resources/views/incidentes/create.blade.php << 'BLADEEOF'
@extends('layouts.app')

@section('content')
<div class="container">
    <h2>Reportar Incidente de Ciberseguridad (Artículo 11)</h2>

    @if ($errors->any())
        <div class="alert alert-danger">
            @foreach ($errors->all() as $error) <p>{{ $error }}</p> @endforeach
        </div>
    @endif

    <form action="{{ route('incidentes.store') }}" method="POST">
        @csrf
        <div class="mb-3">
            <label>Institución afectada</label>
            <input type="text" name="institucion" class="form-control" value="{{ old('institucion') }}" required>
        </div>
        <div class="mb-3">
            <label>Encargado de ciberseguridad</label>
            <input type="text" name="encargado_ciberseguridad" class="form-control" value="{{ old('encargado_ciberseguridad') }}" required>
        </div>
        <div class="mb-3">
            <label>Área afectada</label>
            <input type="text" name="area_afectada" class="form-control" value="{{ old('area_afectada') }}" required>
        </div>
        <div class="mb-3">
            <label>Nivel de alerta</label>
            <select name="nivel_alerta" class="form-control" required>
                <option value="">Seleccione</option>
                <option value="crítico" {{ old('nivel_alerta') === 'crítico' ? 'selected' : '' }}>Crítico</option>
                <option value="alto"    {{ old('nivel_alerta') === 'alto'    ? 'selected' : '' }}>Alto</option>
                <option value="medio"   {{ old('nivel_alerta') === 'medio'   ? 'selected' : '' }}>Medio</option>
                <option value="bajo"    {{ old('nivel_alerta') === 'bajo'    ? 'selected' : '' }}>Bajo</option>
            </select>
        </div>
        <div class="mb-3">
            <label>Fecha y hora del incidente</label>
            <input type="datetime-local" name="fecha_hora_incidente" class="form-control"
                   value="{{ old('fecha_hora_incidente') }}" required>
        </div>
        <div class="mb-3">
            <label>Descripción (opcional)</label>
            <textarea name="descripcion" class="form-control" rows="3">{{ old('descripcion') }}</textarea>
        </div>
        <button type="submit" class="btn btn-primary">Reportar al CSIRT</button>
    </form>
</div>
@endsection
BLADEEOF

ok "Vistas creadas."

# ─── PASO 18: Crear seeder ────────────────────────────────────────────────────
info "Creando RoleSeeder..."

cat > database/seeders/RoleSeeder.php << 'PHPEOF'
<?php
namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;
use Spatie\Permission\Models\Role;

class RoleSeeder extends Seeder
{
    public function run(): void
    {
        app()[\Spatie\Permission\PermissionRegistrar::class]->forgetCachedPermissions();

        Role::firstOrCreate(['name' => 'admin']);
        Role::firstOrCreate(['name' => 'usuario']);

        $admin = User::firstOrCreate(
            ['email' => 'admin@sistema.cl'],
            ['name' => 'Administrador', 'password' => Hash::make('admin123456'), 'is_habilitado' => true]
        );
        $admin->assignRole('admin');

        $user = User::firstOrCreate(
            ['email' => 'reportante@sistema.cl'],
            ['name' => 'Reportante', 'password' => Hash::make('reporte123456'), 'is_habilitado' => true]
        );
        $user->assignRole('usuario');
    }
}
PHPEOF

ok "RoleSeeder creado."

# ─── PASO 19: Ejecutar migraciones y seeders ─────────────────────────────────
info "Ejecutando migraciones..."
php artisan migrate --force
ok "Migraciones ejecutadas."

info "Ejecutando seeders..."
php artisan db:seed --class=RoleSeeder --force
ok "Seeders ejecutados."

# ─── PASO 20: Optimizar la aplicación ────────────────────────────────────────
info "Optimizando la aplicación..."
php artisan config:cache
php artisan route:cache
php artisan view:cache
ok "Caché de configuración generada."

# ─── FINALIZACIÓN ─────────────────────────────────────────────────────────────
echo ""
echo -e "${GREEN}╔══════════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║         ✅  INSTALACIÓN COMPLETADA EXITOSAMENTE       ║${NC}"
echo -e "${GREEN}╚══════════════════════════════════════════════════════╝${NC}"
echo ""
echo -e "  Ejecuta el servidor con:  ${YELLOW}php artisan serve${NC}"
echo -e "  URL:                       ${YELLOW}http://127.0.0.1:8000${NC}"
echo ""
echo -e "  ${BLUE}Credenciales de acceso:${NC}"
echo -e "  Admin:     admin@sistema.cl       / admin123456"
echo -e "  Reportante: reportante@sistema.cl / reporte123456"
echo ""
echo -e "  ${YELLOW}⚠️  Recuerda configurar las credenciales SMTP en .env${NC}"
echo -e "  ${YELLOW}⚠️  Cambia las contraseñas de los usuarios en producción${NC}"
echo ""
