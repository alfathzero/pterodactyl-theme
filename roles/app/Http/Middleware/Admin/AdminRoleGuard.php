<?php

namespace Pterodactyl\Http\Middleware\Admin;

use Closure;
use Illuminate\Http\Request;
use Pterodactyl\Support\MainAdmin;
use Symfony\Component\HttpKernel\Exception\AccessDeniedHttpException;
use Symfony\Component\HttpKernel\Exception\HttpException;

/**
 * Path-based access guard for panel roles.
 *
 * Applied to the /admin route group and to /api/application. Non-main
 * admins only get the dashboard, API keys, users, servers, widgets, and
 * (level 2+) the Roles page. Everything else is main-admin only.
 */
class AdminRoleGuard
{
    protected array $allowedPrefixes = [
        'admin',
        'admin/users',
        'admin/servers',
        'admin/widgets',
    ];

    public function handle(Request $request, Closure $next): mixed
    {
        $user = $request->user();
        if (!$user || !$user->root_admin) {
            throw new AccessDeniedHttpException('Akses Ditolak! Anda bukan Administrator.');
        }

        if (MainAdmin::id() <= 0) {
            throw new HttpException(
                503,
                'PANEL_MAIN_ADMIN_ID belum diset. Jalankan roles-install.sh dengan --main-admin-id <ID owner panel>.'
            );
        }

        if (MainAdmin::is($user)) {
            return $next($request);
        }

        $path = trim($request->path(), '/');

        // Application API is main-admin only. Client API (/api/client) is untouched.
        if ($path === 'api/application' || str_starts_with($path, 'api/application/')) {
            throw new AccessDeniedHttpException(
                'Akses Ditolak! Application API hanya untuk Admin Utama.'
            );
        }

        // Creating a role is main-admin only.
        if ($path === 'admin/roles/new') {
            throw new AccessDeniedHttpException('Akses Ditolak! Hanya Admin Utama yang dapat membuat role.');
        }

        // Roles page: Level 2 can manage Level 1, Level 3 can manage Level 1-2.
        if ($path === 'admin/roles' || str_starts_with($path, 'admin/roles/')) {
            $level = (int) ($user->panelRole?->level ?? 0);
            if ($level >= 2) {
                return $next($request);
            }

            throw new AccessDeniedHttpException(
                'Akses Ditolak! Halaman Roles minimal Level 2.'
            );
        }

        foreach ($this->allowedPrefixes as $prefix) {
            if ($path === $prefix) {
                return $next($request);
            }

            // 'admin' hanya untuk dashboard, bukan seluruh sub-path admin.
            if ($prefix !== 'admin' && str_starts_with($path, $prefix . '/')) {
                return $next($request);
            }
        }

        throw new AccessDeniedHttpException(
            'Akses Ditolak! Halaman ini hanya untuk Admin Utama.'
        );
    }
}
