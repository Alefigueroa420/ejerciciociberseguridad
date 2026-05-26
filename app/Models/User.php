<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Spatie\Permission\Traits\HasRoles;

class User extends Authenticatable
{
    use HasFactory, Notifiable, HasRoles;

    /**
     * CORRECCIÓN: $fillable debe incluir is_habilitado explícitamente
     * para que User::create() funcione en el seeder sin lanzar
     * MassAssignmentException.
     */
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

    protected function casts(): array
    {
        return [
            'email_verified_at' => 'datetime',
            'password'          => 'hashed',
            'is_habilitado'     => 'boolean', // cast para evitar comparaciones frágiles con 0/1
        ];
    }
}
