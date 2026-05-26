<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;
use Spatie\Permission\Models\Role;

class RoleSeeder extends Seeder
{
    /**
     * CORRECCIÓN 1: el documento importaba Permission pero nunca la usaba.
     * Eliminado el use innecesario.
     *
     * CORRECCIÓN 2: el documento no tenía la declaración completa del namespace
     * ni los use statements — solo el método run() flotando.
     *
     * CORRECCIÓN 3: Spatie cachea permisos/roles. Antes de correr el seeder
     * en un sistema que ya tuvo datos, hay que limpiar la caché. Agregamos
     * el resetCachedRoles() por si se corre db:seed --class=RoleSeeder
     * en un ambiente donde ya existían roles.
     */
    public function run(): void
    {
        // Limpiar caché de Spatie para evitar conflictos si se re-ejecuta
        app()[\Spatie\Permission\PermissionRegistrar::class]->forgetCachedPermissions();

        // Crear roles (firstOrCreate para poder re-ejecutar sin duplicados)
        $roleAdmin   = Role::firstOrCreate(['name' => 'admin',   'guard_name' => 'web']);
        $roleUsuario = Role::firstOrCreate(['name' => 'usuario', 'guard_name' => 'web']);

        // Usuario administrador
        $admin = User::firstOrCreate(
            ['email' => 'admin@sistema.cl'],
            [
                'name'         => 'Administrador',
                'password'     => Hash::make('admin123456'),
                'is_habilitado' => true,
            ]
        );
        $admin->assignRole($roleAdmin);

        // Usuario reportante estándar
        $reportante = User::firstOrCreate(
            ['email' => 'reportante@sistema.cl'],
            [
                'name'         => 'Reportante',
                'password'     => Hash::make('reporte123456'),
                'is_habilitado' => true,
            ]
        );
        $reportante->assignRole($roleUsuario);

        $this->command->info('✅ Roles y usuarios creados correctamente.');
        $this->command->info('   Admin:     admin@sistema.cl / admin123456');
        $this->command->info('   Reportante: reportante@sistema.cl / reporte123456');
    }
}
