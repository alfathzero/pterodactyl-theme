<?php

namespace Pterodactyl\Http\Controllers\Admin;

use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\View\View;
use Prologue\Alerts\AlertsMessageBag;
use Pterodactyl\Exceptions\DisplayException;
use Pterodactyl\Http\Controllers\Controller;
use Pterodactyl\Models\PanelRole;
use Pterodactyl\Models\User;
use Pterodactyl\Support\MainAdmin;

class RoleController extends Controller
{
    public function __construct(private AlertsMessageBag $alert)
    {
    }

    public function index(): View
    {
        $actor = $this->actor();
        $query = PanelRole::query()
            ->orderBy('level', 'asc')
            ->withCount('users');

        if (!MainAdmin::is($actor)) {
            $query->where('level', '<', $actor->panelRoleLevel());
        }

        return view('admin.roles.index', [
            'roles' => $query->get(),
            'actor' => $actor,
        ]);
    }

    public function create(): View
    {
        throw new DisplayException(
            'Role panel sudah tetap 5 level (Admin, Partner, Owner, Business, Developer) dan tidak bisa ditambah.'
        );
    }

    public function store(Request $request): RedirectResponse
    {
        throw new DisplayException(
            'Role panel sudah tetap 5 level (Admin, Partner, Owner, Business, Developer) dan tidak bisa ditambah.'
        );
    }

    public function view(Request $request, PanelRole $role): View
    {
        $actor = $this->actor();
        $this->assertCanSee($actor, $role);

        $users = $role->users()
            ->with('creator')
            ->paginate(50);

        $mainAdmin = User::withoutGlobalScopes()->find(MainAdmin::id());

        return view('admin.roles.view', [
            'role' => $role,
            'users' => $users,
            'actor' => $actor,
            'mainAdmin' => $mainAdmin,
        ]);
    }

    public function update(Request $request, PanelRole $role): RedirectResponse
    {
        $this->assertMain();

        if ($role->isSystem()) {
            throw new DisplayException('Role system tidak bisa diubah.');
        }

        $this->validate($request, [
            'name' => 'required|string|max:191',
            'level' => 'required|integer|min:1|unique:panel_roles,level,' . $role->id,
        ]);

        $role->update([
            'name' => $request->input('name'),
            'level' => (int) $request->input('level'),
        ]);

        $this->alert->success('Role diperbarui.')->flash();

        return redirect()->route('admin.roles.view', $role->id);
    }

    public function delete(Request $request, PanelRole $role): RedirectResponse
    {
        $this->assertMain();

        if ($role->isSystem()) {
            throw new DisplayException('Role system tidak bisa dihapus.');
        }

        if ($role->users()->count() > 0) {
            throw new DisplayException('Role masih punya anggota. Keluarkan anggotanya dulu.');
        }

        $role->delete();
        $this->alert->success('Role dihapus.')->flash();

        return redirect()->route('admin.roles');
    }

    public function assignUser(Request $request, PanelRole $role): RedirectResponse
    {
        $actor = $this->actor();
        $this->assertCanAssign($actor, $role);

        $userId = (int) $request->input('user_id');
        /** @var User|null $user */
        $user = User::find($userId);

        if (!$user) {
            throw new DisplayException('User dengan ID tersebut tidak ditemukan.');
        }

        if ($user->id === $actor->id && !MainAdmin::is($actor)) {
            throw new DisplayException('Anda tidak boleh memindahkan role akun Anda sendiri.');
        }

        if (MainAdmin::is($user) && !MainAdmin::is($actor)) {
            throw new DisplayException('Akses Ditolak! Admin Utama dilindungi.');
        }

        if (!MainAdmin::is($actor) && !$user->is($actor) && (int) $user->creator_id !== (int) $actor->id) {
            throw new DisplayException('Akses Ditolak! User ini di luar lingkup akun Anda.');
        }

        if (MainAdmin::is($user) && !$role->isAtLeast(5)) {
            throw new DisplayException('Admin Utama harus tetap di role Level 5 (Developer Panel).');
        }

        if (!$user->is($actor) && (int) $role->level >= PanelRole::LEVEL_DEVELOPER) {
            throw new DisplayException(
                'Akses Ditolak! Developer Panel hanya bisa dipegang Admin Utama.'
            );
        }

        if ((int) $user->panel_role_id === (int) $role->id) {
            $this->alert->info("User '{$user->username}' sudah ada di role {$role->name}.")->flash();

            return redirect()->route('admin.roles.view', $role->id);
        }

        if (!MainAdmin::is($actor) && $user->panelRoleLevel() >= $actor->panelRoleLevel()) {
            throw new DisplayException(
                'Akses Ditolak! Anda tidak bisa mengubah user dengan level setara atau lebih tinggi.'
            );
        }

        $user->update([
            'panel_role_id' => $role->id,
            'root_admin' => true,
        ]);

        $this->alert->success("User '{$user->username}' dimasukkan ke role {$role->name}.")->flash();

        return redirect()->route('admin.roles.view', $role->id);
    }

    public function removeUser(Request $request, PanelRole $role, User $user): RedirectResponse
    {
        $actor = $this->actor();
        $this->assertCanAssign($actor, $role);

        if (MainAdmin::is($user)) {
            throw new DisplayException('Admin Utama tidak bisa dikeluarkan dari role.');
        }

        if ($user->id === $actor->id && !MainAdmin::is($actor)) {
            throw new DisplayException('Anda tidak boleh mengeluarkan diri sendiri dari role.');
        }

        if ((int) $user->panel_role_id !== (int) $role->id) {
            throw new DisplayException("User '{$user->username}' bukan anggota role ini.");
        }

        if (!MainAdmin::is($actor) && $user->panelRoleLevel() >= $actor->panelRoleLevel()) {
            throw new DisplayException(
                'Akses Ditolak! Anda tidak bisa mengeluarkan user dengan level setara atau lebih tinggi.'
            );
        }

        $user->update([
            'panel_role_id' => 0,
            'root_admin' => false,
        ]);

        $this->alert->success("User '{$user->username}' dikeluarkan dari role {$role->name}.")->flash();

        return redirect()->route('admin.roles.view', $role->id);
    }

    private function actor(): User
    {
        /** @var User $user */
        $user = auth()->user();

        return $user;
    }

    private function assertMain(): void
    {
        if (!MainAdmin::is($this->actor())) {
            throw new DisplayException('Akses Ditolak! Hanya Admin Utama yang dapat mengelola role.');
        }
    }

    private function assertCanSee(User $actor, PanelRole $role): void
    {
        if (MainAdmin::is($actor)) {
            return;
        }

        if ($role->level >= $actor->panelRoleLevel()) {
            throw new DisplayException('Akses Ditolak! Role ini di luar wewenang Anda.');
        }
    }

    private function assertCanAssign(User $actor, PanelRole $role): void
    {
        if (MainAdmin::is($actor)) {
            return;
        }

        if ($role->level >= $actor->panelRoleLevel()) {
            throw new DisplayException(
                'Akses Ditolak! Anda hanya bisa mengelola role di bawah level Anda.'
            );
        }
    }
}
