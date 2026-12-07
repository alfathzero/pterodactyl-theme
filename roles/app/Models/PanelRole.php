<?php

namespace Pterodactyl\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class PanelRole extends Model
{
    protected $table = 'panel_roles';

    protected $fillable = [
        'name',
        'level',
        'is_system',
    ];

    protected $casts = [
        'level' => 'integer',
        'is_system' => 'boolean',
    ];

    public function users(): HasMany
    {
        return $this->hasMany(User::class, 'panel_role_id');
    }

    public function isSystem(): bool
    {
        return $this->is_system === true;
    }

    public function isAtLeast(int $level): bool
    {
        return $this->level >= $level;
    }
}
