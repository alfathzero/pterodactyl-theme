<?php

namespace Pterodactyl\Support;

use Pterodactyl\Models\User;

class MaintenanceState
{
    public static function path(): string
    {
        return storage_path('app/maintenance.json');
    }

    public static function defaults(): array
    {
        return [
            'enabled' => false,
            'title' => 'Maintenance',
            'message' => 'Website sedang dalam pemeliharaan, kembali lagi nanti.',
            'badge' => 'PEMELIHARAAN',
            'brand' => (string) config('app.name', 'Pterodactyl'),
            'progress' => 60,
            'eta' => '',
            'admin_ids' => array_values(array_filter([
                (int) (config('pterodactyl.panel_main_admin_id') ?: config('pterodactyl.main_admin_id')),
            ])),
            'allow_ips' => [],
            'updated_at' => null,
        ];
    }

    public static function read(): array
    {
        $defaults = self::defaults();
        $path = self::path();

        if (!is_file($path)) {
            return $defaults;
        }

        $raw = @file_get_contents($path);
        $data = json_decode((string) $raw, true);
        if (!is_array($data)) {
            return $defaults;
        }

        $data = array_merge($defaults, $data);
        $data['enabled'] = (bool) $data['enabled'];
        $data['admin_ids'] = array_values(array_filter(array_map('intval', (array) $data['admin_ids'])));
        $data['allow_ips'] = array_values(array_filter(array_map('trim', (array) $data['allow_ips'])));

        return $data;
    }

    public static function write(array $data): void
    {
        $data = array_merge(self::defaults(), $data);
        $data['enabled'] = (bool) $data['enabled'];
        $data['admin_ids'] = array_values(array_filter(array_map('intval', (array) $data['admin_ids'])));
        $data['allow_ips'] = array_values(array_filter(array_map('trim', (array) $data['allow_ips'])));
        $data['updated_at'] = now()->toIso8601String();

        $json = json_encode($data, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
        $path = self::path();
        $dir = dirname($path);

        if (!is_dir($dir)) {
            @mkdir($dir, 0775, true);
        }

        $tmp = $path . '.tmp';
        file_put_contents($tmp, $json . "\n", LOCK_EX);
        @chmod($tmp, 0664);
        rename($tmp, $path);
    }

    public static function enabled(): bool
    {
        return (bool) (self::read()['enabled'] ?? false);
    }

    public static function viewData(): array
    {
        $d = self::read();
        $progress = $d['progress'];
        $progress = is_numeric($progress) ? max(0, min(100, (int) $progress)) : null;

        return [
            'title' => (string) $d['title'],
            'message' => (string) $d['message'],
            'badge' => (string) $d['badge'],
            'brand' => (string) $d['brand'],
            'progress' => $progress,
            'eta' => (string) $d['eta'],
        ];
    }

    public static function isAdmin(User $user): bool
    {
        $d = self::read();

        return (bool) $user->root_admin
            && in_array((int) $user->id, $d['admin_ids'], true);
    }

    public static function allowsIp(string $ip): bool
    {
        $d = self::read();

        foreach ($d['allow_ips'] as $allowed) {
            if ($allowed === $ip) {
                return true;
            }
            if (str_contains($allowed, '*') && fnmatch($allowed, $ip)) {
                return true;
            }
        }

        return false;
    }
}
