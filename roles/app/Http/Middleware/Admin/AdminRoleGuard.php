<?php

namespace Pterodactyl\Http\Middleware\Admin;

use Closure;
use Illuminate\Http\Request;
use Pterodactyl\Models\PanelRole;
use Pterodactyl\Support\MainAdmin;
use Symfony\Component\HttpKernel\Exception\AccessDeniedHttpException;
use Symfony\Component\HttpKernel\Exception\HttpException;

/**
 * Path-based access guard for panel roles.
 *
 * Applied to the /admin route group and to /api/application.
 *
 * Aturan akses:
 *  - Admin Utama / Developer Panel (level 5): semua.
 *  - Application API: semua akun yang sudah punya role (level 1-5).
 *  - Widget & pengumuman: Developer Panel (level 5) saja.
 *  - Halaman Roles: Partner Panel (2) ke atas.
 *  - Settings, database, location, node, mount, nest: Admin Utama saja.
 */
class AdminRoleGuard
{
    protected array $allowedPrefixes = [
        'admin',
        'admin/users',
        'admin/servers',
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
        $level = (int) ($user->panelRole?->level ?? 0);

        // Developer Panel (5) tidak digembok. Normalnya hanya Admin Utama.
        if ($level >= PanelRole::LEVEL_DEVELOPER) {
            return $next($request);
        }

        // Application API: terbuka untuk semua akun yang sudah punya role.
        if ($path === 'api/application' || str_starts_with($path, 'api/application/')
            || $path === 'admin/api' || str_starts_with($path, 'admin/api/')) {
            if ($level >= PanelRole::LEVEL_ADMIN) {
                return $next($request);
            }

            throw new AccessDeniedHttpException(
                'Akses Ditolak! Application API hanya untuk akun yang sudah punya role.'
            );
        }

        // Widget & pengumuman: Developer Panel / Admin Utama.
        if ($path === 'admin/widgets' || str_starts_with($path, 'admin/widgets/')) {
            if ($level >= PanelRole::LEVEL_DEVELOPER) {
                return $next($request);
            }

            throw new AccessDeniedHttpException(
                'Akses Ditolak! Widget & pengumuman hanya untuk Developer Panel.'
            );
        }

        // Membuat role baru tidak diperlukan: role panel sudah tetap 5 level.
        if ($path === 'admin/roles/new') {
            throw new AccessDeniedHttpException(
                'Akses Ditolak! Role panel sudah tetap 5 level dan tidak bisa ditambah.'
            );
        }

        // Halaman Roles: Partner Panel (2) ke atas.
        if ($path === 'admin/roles' || str_starts_with($path, 'admin/roles/')) {
            if ($level >= PanelRole::LEVEL_PARTNER) {
                return $next($request);
            }

            throw new AccessDeniedHttpException(
                'Akses Ditolak! Halaman Roles minimal Level 2 (Partner Panel).'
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
