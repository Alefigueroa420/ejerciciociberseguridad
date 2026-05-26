<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class OtpCode extends Model
{
    use HasFactory;

    protected $fillable = [
        'user_id',
        'code',
        'expires_at',
    ];

    /**
     * CORRECCIÓN: sin este cast, la comparación
     * ->where('expires_at', '>', Carbon::now()) funciona en SQL,
     * pero si se accede a $otp->expires_at en PHP es un string,
     * no un Carbon. El cast lo convierte automáticamente.
     */
    protected function casts(): array
    {
        return [
            'expires_at' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    /**
     * Helper: verifica si el código ya venció.
     */
    public function isExpired(): bool
    {
        return $this->expires_at->isPast();
    }
}
