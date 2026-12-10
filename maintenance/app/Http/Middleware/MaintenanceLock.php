<?php

namespace Pterodactyl\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Pterodactyl\Support\MaintenanceState;
use Symfony\Component\HttpFoundation\Response;

class MaintenanceLock
{
    /**
     * Block panel access while maintenance mode is enabled.
     *
     * Rules:
     *  - Wings / daemon API (/api/remote) is never blocked.
     *  - Maintenance pages and the hidden admin login POST stay reachable.
     *  - Every panel API (/api/application, /api/client) is blocked.
     *  - Logged-in bypass admins and whitelisted IPs keep full web access.
     */
    public function handle(Request $request, Closure $next): mixed
    {
        if (!MaintenanceState::enabled()) {
            return $next($request);
        }

        $path = trim($request->path(), '/');

        // Wings must stay online, otherwise servers go down.
        if ($path === 'api/remote' || str_starts_with($path, 'api/remote/')) {
            return $next($request);
        }

        // Maintenance pages themselves must render.
        if ($path === 'maintenance' || str_starts_with($path, 'maintenance/')) {
            return $next($request);
        }

        // Hidden admin login form on the maintenance page (including 2FA step).
        if ($request->isMethod('post')
            && in_array($path, ['auth/login', 'auth/login/checkpoint'], true)
            && $request->boolean('maintenance_admin')) {
            return $next($request);
        }

        // All panel APIs are locked while maintenance is active.
        if ($path === 'api' || str_starts_with($path, 'api/')) {
            return $this->jsonResponse();
        }

        // A logged-in bypass admin keeps full access.
        $user = $request->user();
        if ($user && MaintenanceState::isAdmin($user)) {
            return $next($request);
        }

        if (MaintenanceState::allowsIp((string) $request->ip())) {
            return $next($request);
        }

        if ($request->expectsJson() || $request->ajax()) {
            return $this->jsonResponse();
        }

        return response()->view(
            'maintenance.index',
            MaintenanceState::viewData(),
            Response::HTTP_SERVICE_UNAVAILABLE
        );
    }

    private function jsonResponse(): Response
    {
        return response()->json([
            'error' => 'Panel sedang dalam pemeliharaan.',
            'maintenance' => MaintenanceState::viewData(),
        ], Response::HTTP_SERVICE_UNAVAILABLE);
    }
}
