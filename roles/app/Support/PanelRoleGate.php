<?php

namespace Pterodactyl\Support;

use Pterodactyl\Exceptions\DisplayException;
use Pterodactyl\Models\PanelRole;
use Pterodactyl\Models\User;

/**
 * Guard used by user create/update/delete services.
 *
 * Aturan:
 *  - Admin Utama bebas.
 *  - Level 2+ boleh menjadikan user sebagai admin Level 1 lewat form user.
 *  - Level 2+ memakai halaman Roles; batas assign = level di bawahnya
 *    (Partner -> L1, Owner -> L1-2, Business -> L1-3).
 *  - Developer Panel (level 5) hanya untuk Admin Utama, tidak bisa di-assign.
 *  - Tidak ada yang boleh mengubah role/root_admin user setingkat atau lebih tinggi.
 *  - Admin Utama tidak bisa diturunkan, dipindah role, atau dihapus.
 */
class PanelRoleGate
{
    public static function beforeCreate(array &$data): void
    {
        self::guardDeveloperRole($data);

        $actor = auth()->user();
        if (!$actor || MainAdmin::is($actor)) {
            return;
        }

        $wantsAdmin = !empty($data['root_admin']) || !empty($data['panel_role_id']);
        if (!$wantsAdmin) {
            return;
        }

        if ($actor->panelRoleLevel() < 2) {
            throw new DisplayException(
                'Akses Ditolak! Level role Anda tidak boleh membuat akun Administrator. '
                . 'Minimal Level 2 (Partner Panel).'
            );
        }

        // Form user tidak punya pilihan level. Non-main selalu memberi Level 1.
        $data['root_admin'] = true;
        $data['panel_role_id'] = self::roleIdForLevel(1);
    }

    public static function beforeUpdate(User $target, array &$data): void
    {
        self::guardDeveloperRole($data, $target);

        $actor = auth()->user();
        if (!$actor || MainAdmin::is($actor)) {
            return;
        }

        if (MainAdmin::is($target)) {
            throw new DisplayException('Akses Ditolak! Profil Admin Utama dilindungi.');
        }

        if (!self::inScope($actor, $target)) {
            throw new DisplayException('Akses Ditolak! User ini di luar lingkup akun Anda.');
        }

        $actorLevel = $actor->panelRoleLevel();
        $targetLevel = $target->panelRoleLevel();

        if ($target->id !== $actor->id && $targetLevel >= $actorLevel) {
            throw new DisplayException(
                'Akses Ditolak! Anda tidak dapat mengedit user dengan level role setara atau lebih tinggi.'
            );
        }

        $rootAdminChanged = array_key_exists('root_admin', $data)
            && (bool) $data['root_admin'] !== (bool) $target->root_admin;
        $roleChanged = array_key_exists('panel_role_id', $data)
            && (int) $data['panel_role_id'] !== (int) $target->panel_role_id;

        if (!$rootAdminChanged && !$roleChanged) {
            return;
        }

        if ($actorLevel < 2) {
            throw new DisplayException(
                'Akses Ditolak! Level role Anda tidak boleh mengubah status Administrator.'
            );
        }

        // Form user hanya mengirim root_admin. Promosi non-main selalu Level 1.
        if ($rootAdminChanged) {
            if ((bool) $data['root_admin']) {
                $data['panel_role_id'] = self::roleIdForLevel(1);
            } else {
                $data['panel_role_id'] = 0;
            }
        }

        if ($roleChanged) {
            $newRoleId = (int) ($data['panel_role_id'] ?? 0);
            if ($newRoleId > 0) {
                /** @var PanelRole|null $role */
                $role = PanelRole::query()->find($newRoleId);
                if (!$role) {
                    throw new DisplayException('Role yang dipilih tidak ditemukan.');
                }

                if ($role->level >= $actorLevel) {
                    throw new DisplayException(
                        'Akses Ditolak! Anda hanya bisa memberi role di bawah level Anda.'
                    );
                }

                $data['root_admin'] = true;
            } else {
                $data['root_admin'] = false;
            }
        }
    }

    public static function beforeView(User $target): void
    {
        $actor = auth()->user();
        if (!$actor || MainAdmin::is($actor)) {
            return;
        }

        if (!self::inScope($actor, $target)) {
            throw new DisplayException('Akses Ditolak! User ini di luar lingkup akun Anda.');
        }
    }

    public static function beforeServerCreate(array &$data): void
    {
        $actor = auth()->user();
        if (!$actor || MainAdmin::is($actor)) {
            return;
        }

        $ownerId = (int) ($data['owner_id'] ?? 0);
        if ($ownerId <= 0) {
            $data['owner_id'] = $actor->id;

            return;
        }

        // Global scope user: non-main hanya melihat dirinya + user buatannya.
        if (!User::query()->whereKey($ownerId)->exists()) {
            throw new DisplayException(
                'Akses Ditolak! Owner server di luar lingkup akun Anda.'
            );
        }
    }

    public static function beforeServerUpdate(array &$data): void
    {
        $actor = auth()->user();
        if (!$actor || MainAdmin::is($actor)) {
            return;
        }

        if (array_key_exists('owner_id', $data)) {
            throw new DisplayException(
                'Akses Ditolak! Hanya Admin Utama yang dapat memindahkan kepemilikan server.'
            );
        }
    }

    public static function beforeServerTransfer(): void
    {
        $actor = auth()->user();
        if (!$actor || MainAdmin::is($actor)) {
            return;
        }

        throw new DisplayException(
            'Akses Ditolak! Transfer server antar node hanya untuk Admin Utama.'
        );
    }

    public static function beforeDelete(User $target): void
    {
        $actor = auth()->user();
        if (!$actor || MainAdmin::is($actor)) {
            return;
        }

        if (MainAdmin::is($target)) {
            throw new DisplayException('Akses Ditolak! Admin Utama tidak dapat dihapus.');
        }

        if (!self::inScope($actor, $target)) {
            throw new DisplayException('Akses Ditolak! User ini di luar lingkup akun Anda.');
        }

        if ($target->id !== $actor->id && $target->panelRoleLevel() >= $actor->panelRoleLevel()) {
            throw new DisplayException(
                'Akses Ditolak! Anda tidak dapat menghapus user dengan level role setara atau lebih tinggi.'
            );
        }
    }

    private static function guardDeveloperRole(array &$data, ?User $target = null): void
    {
        $newRoleId = (int) ($data['panel_role_id'] ?? 0);
        if ($newRoleId <= 0) {
            return;
        }

        /** @var PanelRole|null $role */
        $role = PanelRole::query()->find($newRoleId);
        if (!$role || (int) $role->level < PanelRole::LEVEL_DEVELOPER) {
            return;
        }

        // Developer Panel hanya untuk Admin Utama yang sudah ada.
        if ($target === null || !MainAdmin::is($target)) {
            throw new DisplayException(
                'Akses Ditolak! Developer Panel hanya bisa dipegang Admin Utama.'
            );
        }
    }

    private static function inScope(User $actor, User $target): bool
    {
        return (int) $target->id === (int) $actor->id
            || (int) $target->creator_id === (int) $actor->id;
    }

    private static function roleIdForLevel(int $level): int
    {
        $id = (int) PanelRole::query()->where('level', $level)->value('id');
        if ($id <= 0) {
            throw new DisplayException(
                "Role Level {$level} tidak ditemukan. Jalankan ulang roles-install.sh."
            );
        }

        return $id;
    }
}
