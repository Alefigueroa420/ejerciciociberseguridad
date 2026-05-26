#!/usr/bin/env bash
# =============================================================================
# install.sh — Sistema de Reporte CSIRT en Laravel 12
# Autor: generado con asistencia de Claude (Anthropic)
# Uso:   bash install.sh
# =============================================================================
# Prerrequisitos (verificados al inicio del script):
#   - PHP >= 8.2
#   - Composer
#   - Node.js + npm
#   - MySQL / MariaDB corriendo
#   - Git
# =============================================================================

set -e  # Abortar ante cualquier error

# ── Colores ────────────────────────────────────────────────────────────────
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
echo -e "${BLUE}=================================================${NC}"
echo -e "${BLUE}  Sistema CSIRT Laravel 12 — Instalador${NC}"
echo -e "${BLUE}=================================================${NC}"
echo ""

# ── Paso 0: Verificar prerrequisitos ──────────────────────────────────────
info "Verificando prerrequisitos..."

command -v php      >/dev/null 2>&1 || fail "PHP no encontrado. Instale PHP 8.2+"
command -v composer >/dev/null 2>&1 || fail "Composer no encontrado."
command -v node     >/dev/null 2>&1 || fail "Node.js no encontrado."
command -v npm      >/dev/null 2>&1 || fail "npm no encontrado."
command -v mysql    >/dev/null 2>&1 || fail "MySQL client no encontrado."

PHP_VERSION=$(php -r "echo PHP_MAJOR_VERSION.'.'.PHP_MINOR_VERSION;")
if [[ $(php -r "echo version_compare(PHP_VERSION, '8.2.0', '>=') ? 1 : 0;") == "0" ]]; then
    fail "Se requiere PHP 8.2+. Version actual: $PHP_VERSION"
fi
ok "PHP $PHP_VERSION detectado"
ok "Composer $(composer --version --no-ansi | cut -d' ' -f3) detectado"
ok "Node $(node -v) / npm $(npm -v) detectados"

# ── Paso 1: Configuración inicial ─────────────────────────────────────────
echo ""
info "Configuración de la base de datos"

read -p "  Nombre del proyecto [sistema-reporte-csirt]: " PROJECT_NAME
PROJECT_NAME=${PROJECT_NAME:-sistema-reporte-csirt}

read -p "  Host de MySQL [127.0.0.1]: " DB_HOST
DB_HOST=${DB_HOST:-127.0.0.1}

read -p "  Puerto MySQL [3306]: " DB_PORT
DB_PORT=${DB_PORT:-3306}

read -p "  Nombre de la base de datos [sistema_csirt]: " DB_DATABASE
DB_DATABASE=${DB_DATABASE:-sistema_csirt}

read -p "  Usuario MySQL [root]: " DB_USERNAME
DB_USERNAME=${DB_USERNAME:-root}

read -s -p "  Contraseña MySQL: " DB_PASSWORD
echo ""

read -p "  Correo para enviar OTPs (Gmail recomendado): " MAIL_USER
read -s -p "  Contraseña de aplicación Gmail: " MAIL_PASSWORD
echo ""

# ── Paso 2: Crear proyecto Laravel ────────────────────────────────────────
echo ""
info "Creando proyecto Laravel 12..."

if [ -d "$PROJECT_NAME" ]; then
    warn "El directorio '$PROJECT_NAME' ya existe. Saltando creación."
else
    composer create-project laravel/laravel "$PROJECT_NAME" --no-interaction
    ok "Proyecto Laravel creado en ./$PROJECT_NAME"
fi

cd "$PROJECT_NAME"

# ── Paso 3: Configurar .env ───────────────────────────────────────────────
info "Configurando .env..."

cp .env.example .env

# Función para reemplazar valores en .env
set_env() {
    local key="$1"
    local value="$2"
    if grep -q "^${key}=" .env; then
        sed -i "s|^${key}=.*|${key}=${value}|" .env
    else
        echo "${key}=${value}" >> .env
    fi
}

set_env "DB_CONNECTION" "mysql"
set_env "DB_HOST"       "$DB_HOST"
set_env "DB_PORT"       "$DB_PORT"
set_env "DB_DATABASE"   "$DB_DATABASE"
set_env "DB_USERNAME"   "$DB_USERNAME"
set_env "DB_PASSWORD"   "$DB_PASSWORD"
set_env "MAIL_MAILER"          "smtp"
set_env "MAIL_HOST"            "smtp.gmail.com"
set_env "MAIL_PORT"            "587"
set_env "MAIL_USERNAME"        "$MAIL_USER"
set_env "MAIL_PASSWORD"        "$MAIL_PASSWORD"
set_env "MAIL_ENCRYPTION"      "tls"
set_env "MAIL_FROM_ADDRESS"    "$MAIL_USER"
set_env "MAIL_FROM_NAME"       "\"Sistema CSIRT\""
set_env "CSIRT_ENVIO_METODO"   "mail"

php artisan key:generate --no-interaction
ok ".env configurado y APP_KEY generada"

# ── Paso 4: Crear base de datos ───────────────────────────────────────────
info "Creando base de datos '$DB_DATABASE' si no existe..."

mysql -h "$DB_HOST" -P "$DB_PORT" -u "$DB_USERNAME" -p"$DB_PASSWORD" \
    -e "CREATE DATABASE IF NOT EXISTS \`$DB_DATABASE\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;" \
    2>/dev/null && ok "Base de datos lista" || warn "No se pudo crear la BD automáticamente. Créala manualmente."

# ── Paso 5: Instalar dependencias PHP ─────────────────────────────────────
info "Instalando dependencias PHP..."
composer install --no-interaction --optimize-autoloader
ok "Dependencias PHP instaladas"

# ── Paso 6: Laravel Breeze ────────────────────────────────────────────────
info "Instalando Laravel Breeze (autenticación)..."
composer require laravel/breeze --dev --no-interaction
php artisan breeze:install blade --no-interaction
ok "Breeze instalado"

# ── Paso 7: Spatie Laravel Permission ─────────────────────────────────────
info "Instalando Spatie Laravel Permission (roles)..."
composer require spatie/laravel-permission --no-interaction
php artisan vendor:publish --provider="Spatie\Permission\PermissionServiceProvider" --no-interaction
ok "Spatie Permission instalado y publicado"

# ── Paso 8: Copiar archivos del sistema CSIRT ─────────────────────────────
info "Copiando archivos del sistema CSIRT..."

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCE_DIR="$SCRIPT_DIR"  # Los archivos .php deben estar junto a este script

# Función de copia con creación de directorio
copy_file() {
    local src="$1"
    local dst="$2"
    if [ -f "$SOURCE_DIR/$src" ]; then
        mkdir -p "$(dirname "$dst")"
        cp "$SOURCE_DIR/$src" "$dst"
        ok "Copiado: $dst"
    else
        warn "Archivo fuente no encontrado: $SOURCE_DIR/$src — créalo manualmente."
    fi
}

# Modelos
copy_file "app/Models/User.php"      "app/Models/User.php"
copy_file "app/Models/Incidente.php" "app/Models/Incidente.php"
copy_file "app/Models/OtpCode.php"   "app/Models/OtpCode.php"

# Middlewares
copy_file "app/Http/Middleware/UsuarioHabilitado.php" "app/Http/Middleware/UsuarioHabilitado.php"
copy_file "app/Http/Middleware/EsAdmin.php"           "app/Http/Middleware/EsAdmin.php"
copy_file "app/Http/Middleware/VerificarOtp.php"      "app/Http/Middleware/VerificarOtp.php"

# Controladores
copy_file "app/Http/Controllers/IncidenteController.php" "app/Http/Controllers/IncidenteController.php"
copy_file "app/Http/Controllers/OtpController.php"       "app/Http/Controllers/OtpController.php"

# Eventos y Listeners
copy_file "app/Events/IncidenteReportado.php"        "app/Events/IncidenteReportado.php"
copy_file "app/Listeners/EnviarReporteAlCSIRT.php"   "app/Listeners/EnviarReporteAlCSIRT.php"
copy_file "app/Listeners/GenerarOtpAlLogin.php"      "app/Listeners/GenerarOtpAlLogin.php"

# Mail
copy_file "app/Mail/ReporteIncidenteMail.php" "app/Mail/ReporteIncidenteMail.php"

# Providers
copy_file "app/Providers/AppServiceProvider.php" "app/Providers/AppServiceProvider.php"

# Bootstrap
copy_file "bootstrap/app.php" "bootstrap/app.php"

# Rutas
copy_file "routes/web.php" "routes/web.php"

# Migraciones
copy_file "database/migrations/2024_01_01_000001_add_is_habilitado_to_users_table.php" \
          "database/migrations/2024_01_01_000001_add_is_habilitado_to_users_table.php"
copy_file "database/migrations/2024_01_01_000002_create_incidentes_table.php" \
          "database/migrations/2024_01_01_000002_create_incidentes_table.php"
copy_file "database/migrations/2024_01_01_000003_create_otp_codes_table.php" \
          "database/migrations/2024_01_01_000003_create_otp_codes_table.php"

# Seeder
copy_file "database/seeders/RoleSeeder.php" "database/seeders/RoleSeeder.php"

# Vistas
copy_file "resources/views/emails/reporte-incidente.blade.php" \
          "resources/views/emails/reporte-incidente.blade.php"

# ── Paso 9: Migraciones ───────────────────────────────────────────────────
info "Ejecutando migraciones..."
php artisan migrate --no-interaction --force
ok "Migraciones completadas"

# ── Paso 10: Seeder ───────────────────────────────────────────────────────
info "Ejecutando seeder de roles y usuarios..."
php artisan db:seed --class=RoleSeeder --no-interaction
ok "Roles y usuarios creados"

# ── Paso 11: Assets frontend ──────────────────────────────────────────────
info "Instalando y compilando assets frontend..."
npm install
npm run build
ok "Assets compilados"

# ── Paso 12: Permisos de storage ─────────────────────────────────────────
info "Configurando permisos de storage y cache..."
chmod -R 775 storage bootstrap/cache
php artisan storage:link --no-interaction 2>/dev/null || true
php artisan config:clear
php artisan route:clear
php artisan view:clear
ok "Permisos y caché listos"

# ── Resumen final ─────────────────────────────────────────────────────────
echo ""
echo -e "${GREEN}=================================================${NC}"
echo -e "${GREEN}  ✅ Instalación completada exitosamente${NC}"
echo -e "${GREEN}=================================================${NC}"
echo ""
echo -e "  ${BLUE}Iniciar servidor:${NC}"
echo -e "    cd $PROJECT_NAME && php artisan serve"
echo ""
echo -e "  ${BLUE}URL del sistema:${NC}   http://127.0.0.1:8000"
echo ""
echo -e "  ${BLUE}Credenciales:${NC}"
echo -e "    Admin:      admin@sistema.cl      / admin123456"
echo -e "    Reportante: reportante@sistema.cl / reporte123456"
echo ""
echo -e "  ${YELLOW}⚠️  Recuerda:${NC}"
echo -e "    - Cambiar las contraseñas antes de poner en producción"
echo -e "    - Configurar CSIRT_ENVIO_METODO=api en .env para envío por API REST"
echo -e "    - Configurar un queue worker para envíos en background:"
echo -e "      php artisan queue:work"
echo ""
