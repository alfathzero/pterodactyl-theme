<?php

namespace Pterodactyl\Support;

use Pterodactyl\Models\User;

/**
 * Single source of truth for the panel owner / main admin.
 *
 * The ID never has a hardcoded fallback: the installer writes
 * PANEL_MAIN_ADMIN_ID into .env and config/pterodactyl.php. If it is
 * missing, role management fails loudly instead of silently granting
 * the wrong account full control.
 */
class MainAdmin
{
    public static function id(): int
    {
        $id = (int) config('pterodactyl.panel_main_admin_id', 0);
        if ($id <= 0) {
            $id = (int) config('pterodactyl.main_admin_id', 0);
        }
        if ($id <= 0) {
            $id = (int) env('PANEL_MAIN_ADMIN_ID', 0);
        }

        return $id;
    }

    public static function is(?User $user): bool
    {
        return $user !== null && self::id() > 0 && (int) $user->id === self::id();
    }

    public static function ensureConfigured(): void
    {
        if (self::id() <= 0) {
            throw new \RuntimeException(
                'PANEL_MAIN_ADMIN_ID belum diset. Jalankan ulang roles-install.sh '
                . 'dengan --main-admin-id <ID user owner panel>.'
            );
        }
    }
}
