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

    public function canUseApplicationApi(): bool
    {
        return $this->isMainAdmin() || $this->panelRoleLevel() >= PanelRole::LEVEL_ADMIN;
    }

    /**
     * Widget & pengumuman: hanya Developer Panel (level 5) / Admin Utama.
     * Level 5 memang hanya bisa dipegang Admin Utama.
     */
    public function canManageWidgets(): bool
    {
        return $this->isMainAdmin() || $this->panelRoleLevel() >= PanelRole::LEVEL_DEVELOPER;
    }

    /**
     * Halaman Roles: Partner Panel (2) ke atas + Admin Utama.
     * Batas role yang boleh diberikan mengikuti level aktor:
     * Partner -> L1, Owner -> L1-2, Business -> L1-3.
     */
    public function canManageRoles(): bool
    {
        return $this->isMainAdmin() || $this->panelRoleLevel() >= PanelRole::LEVEL_PARTNER;
    }

    public function canCreateAdmin(): bool
    {
        return $this->isMainAdmin() || $this->panelRoleLevel() >= PanelRole::LEVEL_PARTNER;
    }

    /**
     * Level tertinggi yang boleh diberikan aktor ke user lain.
     * Admin Utama maksimal Business (4). Developer (5) tidak bisa
     * diberikan ke siapa pun selain Admin Utama sendiri.
     */
    public function maxCreatableRoleLevel(): int
    {
        if ($this->isMainAdmin()) {
            return PanelRole::LEVEL_BUSINESS;
        }

        return max(0, min(PanelRole::LEVEL_BUSINESS, $this->panelRoleLevel() - 1));
    }

    public function canAssignRoleLevel(int $level): bool
    {
        if ($level <= 0) {
            return false;
        }

        if ($this->isMainAdmin()) {
            return $level <= PanelRole::LEVEL_BUSINESS;
        }

        return $level < $this->panelRoleLevel();
    }
}
