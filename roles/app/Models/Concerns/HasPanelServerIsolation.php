<?php

namespace Pterodactyl\Models\Concerns;

use Illuminate\Database\Eloquent\Builder;
use Pterodactyl\Models\User;
use Pterodactyl\Support\MainAdmin;

/**
 * Tenant isolation for the servers table.
 *
 * A non-main admin can only see servers they own plus servers owned by
 * users they created (their reseller customers). The main admin sees all.
 */
trait HasPanelServerIsolation
{
    public static function bootHasPanelServerIsolation(): void
    {
        static::addGlobalScope('panel_server_isolation', function (Builder $builder) {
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
                $query->where('servers.owner_id', $user->id)
                    ->orWhereIn('servers.owner_id', function ($sub) use ($user) {
                        $sub->select('id')
                            ->from('users')
                            ->where('users.creator_id', $user->id);
                    });
            });
        });
    }
}
