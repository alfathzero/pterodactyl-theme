<?php

namespace Pterodactyl\Http\Controllers;

use Illuminate\Http\Request;
use Pterodactyl\Support\MaintenanceState;

class MaintenanceAdminController extends Controller
{
    /**
     * Show the maintenance settings page.
     */
    public function index(Request $request)
    {
        if (!$this->isAllowed($request)) {
            if (MaintenanceState::enabled()) {
                return redirect()->route('maintenance.show');
            }

            abort(403, 'Akses ditolak.');
        }

        return view('maintenance.admin', [
            'state' => MaintenanceState::read(),
            'preview' => MaintenanceState::viewData(),
        ]);
    }

    /**
     * Save maintenance information.
     */
    public function update(Request $request)
    {
        $this->authorizeAdmin($request);

        $data = $request->validate([
            'title' => ['required', 'string', 'max:120'],
            'message' => ['required', 'string', 'max:1000'],
            'badge' => ['nullable', 'string', 'max:60'],
            'brand' => ['nullable', 'string', 'max:120'],
            'progress' => ['nullable', 'integer', 'min:0', 'max:100'],
            'eta' => ['nullable', 'string', 'max:120'],
            'admin_ids' => ['nullable', 'string', 'max:2000'],
            'allow_ips' => ['nullable', 'string', 'max:4000'],
        ]);

        $state = MaintenanceState::read();

        $state['title'] = $data['title'];
        $state['message'] = $data['message'];
        $state['badge'] = (string) ($data['badge'] ?? '');
        $state['brand'] = (string) ($data['brand'] ?? '');
        $state['progress'] = $request->filled('progress') ? (int) $data['progress'] : null;
        $state['eta'] = (string) ($data['eta'] ?? '');
        $state['admin_ids'] = $this->parseIds((string) ($data['admin_ids'] ?? ''));
        $state['allow_ips'] = $this->parseLines((string) ($data['allow_ips'] ?? ''));

        MaintenanceState::write($state);

        return back()->with('maintenance_status', 'Info maintenance disimpan.');
    }

    /**
     * Turn maintenance mode on or off.
     */
    public function toggle(Request $request)
    {
        $this->authorizeAdmin($request);

        $state = MaintenanceState::read();
        $state['enabled'] = !$state['enabled'];
        MaintenanceState::write($state);

        return back()->with('maintenance_status', $state['enabled']
            ? 'Maintenance mode AKTIF.'
            : 'Maintenance mode NONAKTIF.');
    }

    private function isAllowed(Request $request): bool
    {
        $user = $request->user();

        return $user !== null && MaintenanceState::isAdmin($user);
    }

    private function authorizeAdmin(Request $request): void
    {
        if (!$this->isAllowed($request)) {
            abort(403, 'Akses ditolak.');
        }
    }

    private function parseIds(string $raw): array
    {
        $parts = preg_split('/[\s,;]+/', $raw) ?: [];
        $ids = [];

        foreach ($parts as $part) {
            $part = trim($part);
            if ($part !== '' && ctype_digit($part)) {
                $ids[] = (int) $part;
            }
        }

        $ids = array_values(array_unique($ids));

        if (empty($ids)) {
            $ids = [(int) config('pterodactyl.main_admin_id', 6)];
        }

        return $ids;
    }

    private function parseLines(string $raw): array
    {
        $parts = preg_split('/[\r\n,;]+/', $raw) ?: [];
        $lines = [];

        foreach ($parts as $part) {
            $part = trim($part);
            if ($part !== '') {
                $lines[] = $part;
            }
        }

        return array_values(array_unique($lines));
    }
}
