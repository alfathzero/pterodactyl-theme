<?php

namespace Pterodactyl\Models\Concerns;

use Illuminate\Database\Eloquent\Builder;
use Pterodactyl\Models\PanelRole;
use Pterodactyl\Models\User;
use Pterodactyl\Support\MainAdmin;

/**
 * Panel role helpers + tenant isolation for the users table.
 *
 * Loaded as a trait so panel upgrades never silently wipe the role logic:
 * re-run roles-install.sh after an upgrade.
 */
trait HasPanelRole
{
    public function initializeHasPanelRole(): void
    {
        $this->mergeFillable(['panel_role_id', 'creator_id']);
        $this->mergeCasts([
            'panel_role_id' => 'integer',
            'creator_id' => 'integer',
        ]);
    }

    public static function bootHasPanelRole(): void
    {
        static::addGlobalScope('panel_role_isolation', function (Builder $builder) {
            if (!auth()->hasUser()) {
                return;
            }

            /** @var User|null $user */
            $user = auth()->user();
            if (!$user || !$user->root_admin) {
                return;
            }

            if (MainAdmin::is($user)) {
                return;
            }

            $builder->where(function (Builder $query) use ($user) {
                $query->where('users.id', $user->id)
                    ->orWhere('users.creator_id', $user->id);
            });
        });
    }

    public static function mainAdminId(): int
    {
        return MainAdmin::id();
    }

    public function isMainAdmin(): bool
    {
        return MainAdmin::is($this);
    }

    public function panelRole()
    {
        return $this->belongsTo(PanelRole::class, 'panel_role_id');
    }

    public function creator()
    {
        return $this->belongsTo(User::class, 'creator_id');
    }

    public function panelRoleLevel(): int
    {
        return $this->panelRole ? (int) $this->panelRole->level : 0;
    }

    public function canManageRoles(): bool
    {
        return $this->isMainAdmin() || $this->panelRoleLevel() >= 3;
    }

    public function canCreateAdmin(): bool
    {
        return $this->isMainAdmin() || $this->panelRoleLevel() >= 2;
    }

    public function maxCreatableRoleLevel(): int
    {
        if ($this->isMainAdmin()) {
            return PHP_INT_MAX;
        }

        return max(0, $this->panelRoleLevel() - 1);
    }
}
