#!/usr/bin/env bash
# ============================================================
#  roles-install.sh — panel roles + tenant isolation
#
#  Wajib tentukan sendiri siapa Admin Utama / Developer Panel:
#     sudo ./roles-install.sh --yes --main-admin-id 6
#
#  Flag:
#     --main-admin-id N   ID user yang jadi Developer Panel / Admin Utama (wajib)
#     --yes               non-interaktif
#     --dry-run           tampilkan rencana saja
#     --panel DIR         lokasi panel
#
#  Catatan: instalasi ini MENGUBAH akses admin. Baca README.
# ============================================================
set -euo pipefail

PANEL_DIR="${PANEL_DIR:-/var/www/pterodactyl}"
REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
ROLES_DIR="$REPO_DIR/roles"
MAIN_ID="${PANEL_MAIN_ADMIN_ID:-}"
ASSUME_YES=0
DRY_RUN=0
PATCH_ONLY="${PATCH_ONLY:-0}"

log()  { printf '%s\n' "$*"; }
warn() { printf '[!] %s\n' "$*" >&2; }
die()  { printf '[x] %s\n' "$*" >&2; exit 1; }

usage() {
  cat <<'EOF'
roles-install.sh — pasang panel roles + isolasi user/server
  --main-admin-id N   ID user yang jadi Developer Panel / Admin Utama (wajib)
  --panel DIR         lokasi panel (default /var/www/pterodactyl)
  --dry-run           cuma tampilkan rencana
  --yes               non-interaktif
  --help
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --main-admin-id) shift; [ $# -gt 0 ] || die "--main-admin-id butuh nilai"; MAIN_ID="$1" ;;
    --main-admin-id=*) MAIN_ID="${1#*=}" ;;
    --panel) shift; [ $# -gt 0 ] || die "--panel butuh nilai"; PANEL_DIR="$1" ;;
    --dry-run) DRY_RUN=1 ;;
    --yes|-y) ASSUME_YES=1 ;;
    --help|-h) usage; exit 0 ;;
    *) die "flag tidak dikenal: $1 (pakai --help)" ;;
  esac
  shift
done

[ "$PATCH_ONLY" = "1" ] || [ "$(id -u)" -eq 0 ] || die "Jalankan sebagai root (sudo)."
[ -d "$ROLES_DIR" ] || die "folder roles/ ga ada di $REPO_DIR"

PANEL_DIR="$(cd "$PANEL_DIR" 2>/dev/null && pwd)" || die "panel ga ketemu"
[ -f "$PANEL_DIR/artisan" ] || die "$PANEL_DIR bukan folder panel Pterodactyl"

if [ -z "$MAIN_ID" ]; then
  cat >&2 <<'EOF'
[x] --main-admin-id wajib diisi. Tidak ada default.
    Pilih ID user yang jadi Developer Panel / Admin Utama:
      php artisan tinker --execute='echo App\Models\User::withoutGlobalScopes()->where("root_admin",1)->pluck("username","id");'

    Contoh:
      sudo ./roles-install.sh --yes --main-admin-id 6
EOF
  exit 1
fi

case "$MAIN_ID" in
  ''|*[!0-9]*) die "--main-admin-id harus angka (ID user)." ;;
esac
[ "$MAIN_ID" -gt 0 ] || die "--main-admin-id harus lebih besar dari 0."

log "[*] Panel : $PANEL_DIR"
log "[*] Roles : $ROLES_DIR"
log "[*] Owner : ID $MAIN_ID"

# ---------- validasi user (read-only) ----------
USER_JSON=""
if [ "$PATCH_ONLY" != "1" ]; then
  USER_JSON="$(php "$PANEL_DIR/artisan" tinker --execute='
$u = Pterodactyl\Models\User::withoutGlobalScopes()->find((int) '"$MAIN_ID"');
echo json_encode($u ? ["id" => $u->id, "username" => $u->username, "email" => $u->email, "root_admin" => (bool) $u->root_admin] : null);
' 2>/dev/null | tail -n 1)"
  case "$USER_JSON" in
    \{*) ;;
    null) die "User ID $MAIN_ID tidak ditemukan. Batal." ;;
    *) die "gagal query database panel: $USER_JSON" ;;
  esac
  [ "$USER_JSON" != "null" ] || die "User ID $MAIN_ID tidak ditemukan. Batal."
  log "      user: $USER_JSON"
fi

if [ "$DRY_RUN" = "1" ]; then
  log "[dry-run] Rencana:"
  log "  - backup file panel ke *.bak-roles"
  log "  - pasang trait isolasi di User.php + Server.php"
  log "  - pasang AdminRoleGuard di /admin dan /api/application"
  log "  - pasang route /admin/roles + menu Roles"
  log "  - pasang gembok sidebar untuk admin non-utama"
  log "  - pasang gate create/update/delete user"
  log "  - set PANEL_MAIN_ADMIN_ID=$MAIN_ID di .env + config"
  log "  - migrate tabel panel_roles + kolom users.panel_role_id/creator_id"
  log "  - backfill role + bersihkan user role yatim"
  log "  - set user ID $MAIN_ID sebagai Developer Panel (root_admin=1, level 5)"
  log "DRY-RUN selesai. Tidak ada yang diubah."
  exit 0
fi

if [ "$ASSUME_YES" != "1" ]; then
  if [ -r /dev/tty ]; then
    printf 'Lanjut pasang roles + isolasi? Akses admin akan dibatasi. [y/N] '
    read -r answer < /dev/tty || answer=""
    case "$answer" in y|Y|yes|YES) ;; *) die "dibatalkan" ;; esac
  else
    die "bukan TTY. Jalankan ulang dengan --yes kalau sudah yakin."
  fi
fi

STATE="$PANEL_DIR/storage/app/.panel-roles-state.json"
MANIFEST="$PANEL_DIR/storage/app/.panel-roles-created"
BACKUPS=()
CREATED=()
KNOWN_CREATED=()
if [ -f "$MANIFEST" ]; then
  while IFS= read -r line; do
    [ -n "$line" ] && KNOWN_CREATED+=("$line")
  done < "$MANIFEST"
fi

is_known_created() {
  local f="$1" k
  for k in "${KNOWN_CREATED[@]:-}"; do
    [ "$k" = "$f" ] && return 0
  done
  return 1
}

backup_file() {
  local f="$1"
  [ -f "$f" ] || return 0
  [ -f "$f.bak-roles" ] && return 0
  cp -a "$f" "$f.bak-roles"
  BACKUPS+=("$f")
}

rollback_files() {
  local rc=$?
  trap - ERR
  warn "install gagal (exit $rc) — mengembalikan file panel..."
  for f in "${BACKUPS[@]:-}"; do
    [ -f "$f.bak-roles" ] && cp -a "$f.bak-roles" "$f"
  done
  for f in "${CREATED[@]:-}"; do
    [ -f "$f" ] && rm -f "$f"
  done
  die "rollback file selesai. Database tidak diubah."
}
trap rollback_files ERR

# ---------- backup ----------
log "[1/8] Backup file panel..."
for rel in \
  app/Models/User.php \
  app/Models/Server.php \
  app/Providers/RouteServiceProvider.php \
  app/Http/Middleware/AdminAuthenticate.php \
  routes/admin.php \
  app/Services/Users/UserCreationService.php \
  app/Services/Users/UserUpdateService.php \
  app/Http/Controllers/Admin/UserController.php \
  app/Http/Controllers/Admin/RoleController.php \
  app/Http/Controllers/Admin/ServersController.php \
  app/Http/Controllers/Admin/Servers/CreateServerController.php \
  app/Http/Controllers/Admin/Servers/ServerTransferController.php \
  app/Services/Servers/BuildModificationService.php \
  app/Http/Controllers/Admin/ApiController.php \
  resources/views/admin/api/index.blade.php \
  resources/views/layouts/admin.blade.php \
  config/pterodactyl.php
do
  backup_file "$PANEL_DIR/$rel"
done
# File lain yang ikut diubah patch ID hardcode / sanitasi Sano.
while IFS= read -r f; do
  [ -n "$f" ] && backup_file "$f"
done < <(grep -rlE --include='*.php' -- '->id[[:space:]]*(===|!==|==|!=)[[:space:]]*6\b' "$PANEL_DIR/app" 2>/dev/null | grep -v '\.bak' || true)

ROLE_VIEW_DIR="$PANEL_DIR/resources/views/admin/roles"
if [ -d "$ROLE_VIEW_DIR" ]; then
  while IFS= read -r f; do backup_file "$f"; done < <(find "$ROLE_VIEW_DIR" -maxdepth 1 -type f -name '*.blade.php')
fi

# ---------- copy module ----------
log "[2/8] Copy modul roles..."
mkdir -p \
  "$PANEL_DIR/app/Models/Concerns" \
  "$PANEL_DIR/app/Support" \
  "$PANEL_DIR/app/Http/Middleware/Admin" \
  "$PANEL_DIR/app/Http/Controllers/Admin" \
  "$PANEL_DIR/resources/views/admin/roles" \
  "$PANEL_DIR/database/migrations"

copy_new() {
  local src="$1" dst="$2"
  if [ -e "$dst" ]; then
    # File hasil instalasi roles sebelumnya jangan dijadikan backup:
    # kalau di-backup, uninstall malah mengembalikan modulnya sendiri.
    if ! is_known_created "$dst"; then
      backup_file "$dst"
    fi
  else
    CREATED+=("$dst")
  fi
  install -D -m 0644 "$src" "$dst"
}

copy_new "$ROLES_DIR/app/Models/Concerns/HasPanelRole.php" "$PANEL_DIR/app/Models/Concerns/HasPanelRole.php"
copy_new "$ROLES_DIR/app/Models/Concerns/HasPanelServerIsolation.php" "$PANEL_DIR/app/Models/Concerns/HasPanelServerIsolation.php"
copy_new "$ROLES_DIR/app/Models/PanelRole.php" "$PANEL_DIR/app/Models/PanelRole.php"
copy_new "$ROLES_DIR/app/Support/MainAdmin.php" "$PANEL_DIR/app/Support/MainAdmin.php"
copy_new "$ROLES_DIR/app/Support/PanelRoleGate.php" "$PANEL_DIR/app/Support/PanelRoleGate.php"
copy_new "$ROLES_DIR/app/Http/Middleware/Admin/AdminRoleGuard.php" "$PANEL_DIR/app/Http/Middleware/Admin/AdminRoleGuard.php"

# RoleController + views bisa sudah ada (mis. panel Sano): backup sudah dibuat di atas.
install -D -m 0644 "$ROLES_DIR/app/Http/Controllers/Admin/RoleController.php" "$PANEL_DIR/app/Http/Controllers/Admin/RoleController.php"
for v in index new view; do
  install -D -m 0644 "$ROLES_DIR/resources/views/admin/roles/$v.blade.php" "$PANEL_DIR/resources/views/admin/roles/$v.blade.php"
done
for m in "$ROLES_DIR"/database/migrations/*.php; do
  copy_new "$m" "$PANEL_DIR/database/migrations/$(basename "$m")"
done

# ---------- patch panel ----------
log "[3/8] Patch model, route, service..."
PATCH_COUNTS="$(python3 - "$PANEL_DIR" "$MAIN_ID" <<'PYEOF'
import os, re, sys

panel, main_id = sys.argv[1], sys.argv[2]
changes = []

def read(rel):
    p = os.path.join(panel, rel)
    with open(p, encoding='utf-8') as f:
        return p, f.read()

def save(p, old, new):
    if new != old:
        with open(p, 'w', encoding='utf-8') as f:
            f.write(new)

# 0. Netralkan override mod Sano kalau panel lama membawanya.
#    Kita tidak menyalin kodenya: hanya memasang ulang guard vanilla,
#    lalu modul roles kita yang mengatur akses.
def neutralize_sano():
    changed = []

    # AdminAuthenticate: buang blokir path/level Sano. AdminRoleGuard kita
    # yang menentukan halaman mana yang boleh diakses tiap level.
    p, src = read('app/Http/Middleware/AdminAuthenticate.php')
    if src is not None and ('User::mainAdminId' in src or 'admin/roles' in src):
        open(p, 'w', encoding='utf-8').write('''<?php

namespace Pterodactyl\\Http\\Middleware;

use Closure;
use Illuminate\\Http\\Request;
use Symfony\\Component\\HttpKernel\\Exception\\AccessDeniedHttpException;

class AdminAuthenticate
{
    /**
     * Pastikan akun adalah administrator. Pembatasan per level dilakukan
     * oleh AdminRoleGuard.
     */
    public function handle(Request $request, Closure $next): mixed
    {
        $user = $request->user();
        if (!$user || !$user->root_admin) {
            throw new AccessDeniedHttpException('Akses Ditolak! Anda bukan Administrator.');
        }

        return $next($request);
    }
}
''')
        changed.append('AdminAuthenticate.php')

    # UserController: hapus hardcode ID 6 + sanoganteng.json.
    p, src = read('app/Http/Controllers/Admin/UserController.php')
    if src is not None and ('sanoganteng' in src or 'SanoMainAdminGuard' in src):
        src = re.sub(r'^use\s+Pterodactyl\\Support\\SanoMainAdminGuard;\n', '', src, flags=re.M)
        src = re.sub(r'^[ \t]*SanoMainAdminGuard::protect\(\$user\);\n', '', src, flags=re.M)

        # blok proteksi hardcode ID 6 pada delete()
        def drop_id6_block(text):
            marker = 'if ($user->id === 6) {'
            idx = text.find(marker)
            if idx < 0:
                return text
            start = text.rfind('\n', 0, idx) + 1
            i = text.find('{', idx)
            depth = 0
            while i < len(text):
                if text[i] == '{':
                    depth += 1
                elif text[i] == '}':
                    depth -= 1
                    if depth == 0:
                        i += 1
                        break
                i += 1
            end = i
            if end < len(text) and text[end] == '\n':
                end += 1
            return text[:start] + text[end:]

        src = drop_id6_block(src)

        # store(): buang blok Created By Sano ... sebelum creationService
        start = src.find('        $allowedAdminIds = [];')
        end = src.find('        $user = $this->creationService->handle', start)
        if start >= 0 and end > start:
            src = src[:start] + src[end:]

        # update(): buang seluruh blok Sano sebelum updateService
        start = src.find('        $currentUser = auth()->user();')
        end = src.find('        $this->updateService', start)
        if start >= 0 and end > start:
            src = src[:start] + src[end:]

        # sisa komentar header Sano (mis. di delete())
        src = re.sub(r'[ \t]*/\*\*\s*\n[ \t]*\* Created By Sano[\s\S]*?\*/\n', '', src)

        if 'sanoganteng' in src or 'SanoMainAdminGuard' in src or 'Created By Sano' in src:
            sys.exit('[x] gagal membersihkan override Sano di UserController.php')

        open(p, 'w', encoding='utf-8').write(src)
        changed.append('UserController.php')

    if changed:
        changes.extend(changed)


neutralize_sano()


def strip_sano_guard_in_methods(rel, methods):
    """Buang blok 'only main admin' ala Sano di method tertentu.

    Hanya menyasar komentar Created By Sano + if-guard tepat setelahnya.
    Kalau panel bersih (tanpa Sano), tidak ada yang berubah.
    """
    p, src = read(rel)
    if src is None:
        return

    original = src

    def strip_one(text):
        marker = re.search(r'[ \t]*/\*\*\s*\n[ \t]*\* Created By Sano[\s\S]*?\*/\s*\n', text)
        if not marker:
            return text
        if_match = re.search(r'\bif\s*\(', text[marker.end():])
        if not if_match:
            return text
        if_start = marker.end() + if_match.start()
        brace = text.find('{', if_start)
        if brace < 0:
            return text
        depth = 0
        i = brace
        while i < len(text):
            if text[i] == '{':
                depth += 1
            elif text[i] == '}':
                depth -= 1
                if depth == 0:
                    i += 1
                    break
            i += 1
        end = i
        if end < len(text) and text[end] == '\n':
            end += 1
        return text[:marker.start()] + text[end:]

    for name in methods:
        m = re.search(r'public function\s+' + re.escape(name) + r'\s*\(', src)
        if not m:
            continue
        brace = src.find('{', m.end())
        if brace < 0:
            continue
        depth = 0
        i = brace
        while i < len(src):
            if src[i] == '{':
                depth += 1
            elif src[i] == '}':
                depth -= 1
                if depth == 0:
                    i += 1
                    break
            i += 1
        src = src[:brace + 1] + strip_one(src[brace + 1:i - 1]) + src[i - 1:]

    if src != original:
        save(p, original, src)
        changes.append(os.path.basename(rel) + '(sano-guard)')


strip_sano_guard_in_methods('app/Http/Controllers/Admin/ServersController.php', [
    'toggleInstall', 'reinstallServer', 'manageSuspension', 'delete', 'saveStartup',
])
strip_sano_guard_in_methods('app/Services/Servers/BuildModificationService.php', ['handle'])


def replace_literal_main_id():
    """Ganti hardcode ID 6 sisa mod Sano dengan MainAdmin::id()."""
    changed_files = []
    for root, _dirs, files in os.walk(os.path.join(panel, 'app')):
        for name in files:
            if not name.endswith('.php') or '.bak' in name:
                continue
            path = os.path.join(root, name)
            try:
                with open(path, encoding='utf-8') as f:
                    src = f.read()
            except (OSError, UnicodeDecodeError):
                continue
            new = re.sub(r'(->id)\s*===\s*6\b', r'\1 === \\Pterodactyl\\Support\\MainAdmin::id()', src)
            new = re.sub(r'(->id)\s*!==\s*6\b', r'\1 !== \\Pterodactyl\\Support\\MainAdmin::id()', new)
            new = re.sub(r'(->id)\s*==\s*6\b', r'\1 == \\Pterodactyl\\Support\\MainAdmin::id()', new)
            new = re.sub(r'(->id)\s*!=\s*6\b', r'\1 != \\Pterodactyl\\Support\\MainAdmin::id()', new)
            if new != src:
                with open(path, 'w', encoding='utf-8') as f:
                    f.write(new)
                changed_files.append(os.path.relpath(path, panel))
    if changed_files:
        changes.append('hardcode-id6({})'.format(len(changed_files)))


replace_literal_main_id()

# 1. User model trait
p, src = read('app/Models/User.php')
if 'HasPanelRole' not in src:
    new, n = re.subn(r'(class\s+User\s+extends\s+Model\b[^{]*\{)',
                     r'\1\n    use \\Pterodactyl\\Models\\Concerns\\HasPanelRole;\n',
                     src, count=1, flags=re.S)
    if n != 1:
        sys.exit('[x] gagal patch User.php (anchor class User)')
    save(p, src, new); changes.append('User.php')

# 2. Server model trait
p, src = read('app/Models/Server.php')
if 'HasPanelServerIsolation' not in src:
    new, n = re.subn(r'(class\s+Server\s+extends\s+Model\b[^{]*\{)',
                     r'\1\n    use \\Pterodactyl\\Models\\Concerns\\HasPanelServerIsolation;\n',
                     src, count=1, flags=re.S)
    if n != 1:
        sys.exit('[x] gagal patch Server.php (anchor class Server)')
    save(p, src, new); changes.append('Server.php')

# 3. RouteServiceProvider: guard admin + application API
p, src = read('app/Providers/RouteServiceProvider.php')
if 'AdminRoleGuard' not in src:
    new, n1 = re.subn(r'(AdminAuthenticate::class)(\s*\])',
                      r'\1, \\Pterodactyl\\Http\\Middleware\\Admin\\AdminRoleGuard::class\2',
                      src, count=1)
    new2 = new.replace(
        "Route::middleware(['application-api', 'throttle:api.application'])",
        "Route::middleware(['application-api', 'throttle:api.application', "
        "\\Pterodactyl\\Http\\Middleware\\Admin\\AdminRoleGuard::class])",
        1,
    )
    if n1 != 1 or new2 == new:
        sys.exit('[x] gagal patch RouteServiceProvider.php')
    save(p, src, new2); changes.append('RouteServiceProvider.php')

# 4. routes/admin.php: roles block (kalau belum ada)
p, src = read('routes/admin.php')
if 'admin.roles' not in src:
    anchor = "Route::get('/', [Admin\\BaseController::class, 'index'])->name('admin.index');"
    block = """
/* PANEL-ROLES START — panel roles + isolasi */
Route::group(['prefix' => 'roles'], function () {
    Route::get('/', [Admin\\RoleController::class, 'index'])->name('admin.roles');
    Route::get('/new', [Admin\\RoleController::class, 'create'])->name('admin.roles.new');
    Route::post('/new', [Admin\\RoleController::class, 'store']);
    Route::get('/view/{role:id}', [Admin\\RoleController::class, 'view'])->name('admin.roles.view');
    Route::patch('/view/{role:id}', [Admin\\RoleController::class, 'update']);
    Route::delete('/view/{role:id}', [Admin\\RoleController::class, 'delete'])->name('admin.roles.delete');
    Route::post('/view/{role:id}/assign', [Admin\\RoleController::class, 'assignUser'])->name('admin.roles.assign');
    Route::post('/view/{role:id}/remove/{user:id}', [Admin\\RoleController::class, 'removeUser'])->name('admin.roles.remove');
});
/* PANEL-ROLES END */
"""
    if anchor not in src:
        sys.exit('[x] gagal patch routes/admin.php (anchor admin.index)')
    save(p, src, src.replace(anchor, anchor + block, 1))
    changes.append('routes/admin.php')

# 5. UserCreationService gate + creator_id
p, src = read('app/Services/Users/UserCreationService.php')
if 'PanelRoleGate::beforeCreate' not in src:
    anchor = "public function handle(array $data): User\n    {"
    if anchor not in src:
        sys.exit('[x] gagal patch UserCreationService.php')
    add = "\n        \\Pterodactyl\\Support\\PanelRoleGate::beforeCreate($data);\n"
    if 'creator_id' not in src:
        add += ("        if (empty($data['creator_id'])) {\n"
                "            $data['creator_id'] = auth()->id() ?: \\Pterodactyl\\Support\\MainAdmin::id();\n"
                "        }\n")
    save(p, src, src.replace(anchor, anchor + add, 1))
    changes.append('UserCreationService.php')
elif 'creator_id' not in src:
    # jarang: gate ada tapi creator_id belum
    anchor = "public function handle(array $data): User\n    {"
    add = ("\n        if (empty($data['creator_id'])) {\n"
           "            $data['creator_id'] = auth()->id() ?: \\Pterodactyl\\Support\\MainAdmin::id();\n"
           "        }\n")
    save(p, src, src.replace(anchor, anchor + add, 1))
    changes.append('UserCreationService.php(creator)')

# 6. UserUpdateService gate
p, src = read('app/Services/Users/UserUpdateService.php')
if 'PanelRoleGate::beforeUpdate' not in src:
    anchor = "public function handle(User $user, array $data): User\n    {"
    if anchor not in src:
        sys.exit('[x] gagal patch UserUpdateService.php')
    add = "\n        \\Pterodactyl\\Support\\PanelRoleGate::beforeUpdate($user, $data);\n"
    save(p, src, src.replace(anchor, anchor + add, 1))
    changes.append('UserUpdateService.php')

# 7. UserController view + delete gate
p, src = read('app/Http/Controllers/Admin/UserController.php')
if 'PanelRoleGate::beforeView' not in src:
    anchor = "public function view(User $user): View\n    {"
    if anchor not in src:
        sys.exit('[x] gagal patch UserController.php (view)')
    save(p, src, src.replace(anchor, anchor + "\n        \\Pterodactyl\\Support\\PanelRoleGate::beforeView($user);", 1))
    changes.append('UserController.php(view)')

p, src = read('app/Http/Controllers/Admin/UserController.php')
if 'PanelRoleGate::beforeDelete' not in src:
    new, n = re.subn(r'(public function delete\([^)]*User \$user[^)]*\)[^{]*\{)',
                     r'\1\n        \\Pterodactyl\\Support\\PanelRoleGate::beforeDelete($user);\n',
                     src, count=1)
    if n != 1:
        sys.exit('[x] gagal patch UserController.php (delete)')
    save(p, src, new); changes.append('UserController.php')

# 7b. Server creation: owner harus dalam lingkup admin non-main
p, src = read('app/Http/Controllers/Admin/Servers/CreateServerController.php')
if src is not None and 'PanelRoleGate::beforeServerCreate' not in src:
    anchor = '$server = $this->creationService->handle($data);'
    add = "\\Pterodactyl\\Support\\PanelRoleGate::beforeServerCreate($data);\n        "
    if anchor in src:
        save(p, src, src.replace(anchor, add + anchor, 1))
        changes.append('CreateServerController.php')
    else:
        m = re.search(r'(public function store\s*\([^)]*\)[^{]*\{[\s\S]*?\$data\s*=\s*[^\n]+;)', src)
        if m:
            save(p, src, src[:m.end()] + "\n        " + add + src[m.end():])
            changes.append('CreateServerController.php(fallback)')
        else:
            print('[!] lewat: gate create server tidak cocok', file=sys.stderr)
            changes.append('CreateServerController.php(skip)')

# 7c. Server details: non-main tidak boleh pindah owner
p, src = read('app/Http/Controllers/Admin/ServersController.php')
if src is not None and 'PanelRoleGate::beforeServerUpdate' not in src:
    block = ("\n        if ($request->filled('owner_id') && "
             "(int) $request->input('owner_id') !== (int) $server->owner_id) {\n"
             "            \\Pterodactyl\\Support\\PanelRoleGate::beforeServerUpdate($request->only('owner_id'));\n"
             "        }")
    m = re.search(r'(public function setDetails\s*\([^)]*\)[^{]*\{)', src)
    if m:
        save(p, src, src[:m.end()] + block + src[m.end():])
        changes.append('ServersController.php(details)')
    else:
        print('[!] lewat: gate pindah owner server tidak cocok', file=sys.stderr)
        changes.append('ServersController.php(details-skip)')

# 7d. Transfer server: main only
p, src = read('app/Http/Controllers/Admin/Servers/ServerTransferController.php')
if src is not None and 'PanelRoleGate::beforeServerTransfer' not in src:
    add = "\n        \\Pterodactyl\\Support\\PanelRoleGate::beforeServerTransfer();"
    m = re.search(r'(public function transfer\s*\([^)]*\)[^{]*\{)', src)
    if m:
        save(p, src, src[:m.end()] + add + src[m.end():])
        changes.append('ServerTransferController.php')
    else:
        print('[!] lewat: gate transfer server tidak cocok', file=sys.stderr)
        changes.append('ServerTransferController.php(skip)')

# 8. config/pterodactyl.php: owner id dari env, tanpa default angka
p, src = read('config/pterodactyl.php')
if 'panel_main_admin_id' not in src:
    original = src
    src, n = re.subn(r"['\"]main_admin_id['\"]\s*=>\s*[^,\n]+,?",
                     "'main_admin_id' => (int) env('PANEL_MAIN_ADMIN_ID', 0),\n"
                     "    'panel_main_admin_id' => (int) env('PANEL_MAIN_ADMIN_ID', 0),",
                     src, count=1)
    if n == 0:
        src = src.replace("return [",
                          "return [\n"
                          "    'main_admin_id' => (int) env('PANEL_MAIN_ADMIN_ID', 0),\n"
                          "    'panel_main_admin_id' => (int) env('PANEL_MAIN_ADMIN_ID', 0),", 1)
    save(p, original, src)
    changes.append('config/pterodactyl.php')
elif "'main_admin_id' => 6" in src or '"main_admin_id" => 6' in src:
    original = src
    src = re.sub(r"['\"]main_admin_id['\"]\s*=>\s*[^,\n]+,?",
                 "'main_admin_id' => (int) env('PANEL_MAIN_ADMIN_ID', 0),",
                 src, count=1)
    save(p, original, src)
    changes.append('config/pterodactyl.php(main)')

# 8b. Application API: batasi daftar key ke user dalam scope + view null-safe.
#     Tanpa ini, admin non-utama 500 karena $key->user kena global scope isolasi.
p, src = read('app/Http/Controllers/Admin/ApiController.php')
if src is not None and 'PANEL-ROLES-API-SCOPE' not in src:
    repl = ("'keys' => ApiKey::query()\n"
            "                ->where('key_type', ApiKey::TYPE_APPLICATION)\n"
            "                // PANEL-ROLES-API-SCOPE\n"
            "                ->whereIn('user_id', \\Pterodactyl\\Models\\User::query()->select('id'))\n"
            "                ->get(),")
    pat = re.compile(r"'keys'\s*=>\s*ApiKey::query\(\)\s*->where\('key_type',\s*ApiKey::TYPE_APPLICATION\)\s*->get\(\),")
    new, n = pat.subn(lambda m: repl, src, count=1)
    if n != 1:
        print('[!] lewat: scope Application API tidak cocok', file=sys.stderr)
        changes.append('ApiController.php(skip)')
    else:
        save(p, src, new)
        changes.append('ApiController.php(scope)')

p, src = read('resources/views/admin/api/index.blade.php')
if src is not None and 'PANEL-ROLES-API-NULLSAFE' not in src:
    old = '<a href="{{ route(\'admin.users.view\', $key->user->id) }}">{{ $key->user->username }}</a>'
    new = ('@if($key->user){{-- PANEL-ROLES-API-NULLSAFE --}}\n'
           '                                        <a href="{{ route(\'admin.users.view\', $key->user->id) }}">{{ $key->user->username }}</a>\n'
           '                                    @else\n'
           '                                        <span class="text-muted">&mdash;</span>\n'
           '                                    @endif')
    if old in src:
        save(p, src, src.replace(old, new, 1))
        changes.append('admin/api/index.blade.php(nullsafe)')
    else:
        print('[!] lewat: view Application API tidak cocok', file=sys.stderr)
        changes.append('admin/api/index.blade.php(skip)')

# 9. Sidebar admin: menu Roles + gembok untuk admin non-utama.
p, src = read('resources/views/layouts/admin.blade.php')
if src is not None:
    original = src
    # Blok gembok lama dibuang supaya reinstall ikut aturan baru.
    if 'THEME-ROLES-LOCK START' in src:
        src = re.sub(r'\n?\{\{-- THEME-ROLES-LOCK START --\}\}[\s\S]*?\{\{-- THEME-ROLES-LOCK END --\}\}\n?', '\n', src)
    block = r'''
{{-- THEME-ROLES-LOCK START --}}
@php
    $__ptUser = auth()->user();
    $__ptIsMain = \Pterodactyl\Support\MainAdmin::is($__ptUser);
    $__ptLevel = ($__ptUser && method_exists($__ptUser, 'panelRoleLevel')) ? (int) $__ptUser->panelRoleLevel() : 0;
@endphp
@unless ($__ptIsMain)
<style>
.menu-locked { color:#6c757d !important; cursor:not-allowed; opacity:.6; pointer-events:none; display:block; padding:12px 15px; }
.menu-lock-icon { margin-left:6px; font-size:.9em; }
</style>
@endunless
<script>
(function () {
  var isMain = {{ $__ptIsMain ? 'true' : 'false' }};
  var level = {{ (int) $__ptLevel }};
  var rolesUrl = @json(url('/admin/roles'));
  function lockLink(a) {
    var li = a.closest('li') || a.parentElement;
    if (!li || li.querySelector('.menu-locked')) return;
    var s = document.createElement('span');
    s.className = 'menu-locked';
    s.innerHTML = a.innerHTML + ' <i class="fa fa-lock menu-lock-icon"></i>';
    if (a.parentNode) a.parentNode.replaceChild(s, a);
    li.classList.remove('active');
  }
  function addRolesMenu() {
    if (document.querySelector('a[href$="/admin/roles"]')) return;
    var users = document.querySelector('a[href$="/admin/users"]');
    if (!users) return;
    var li = users.closest('li');
    if (!li) return;
    var item = document.createElement('li');
    item.innerHTML = '<a href="' + rolesUrl + '"><i class="fa fa-shield"></i> <span>Roles</span></a>';
    li.parentNode.insertBefore(item, li.nextSibling);
  }
  function lockPath(path) {
    document.querySelectorAll('a[href$="' + path + '"]').forEach(lockLink);
  }
  function run() {
    addRolesMenu();
    if (isMain) return;
    // Menu khusus Admin Utama / Developer Panel.
    ['/admin/settings','/admin/databases','/admin/locations','/admin/nodes','/admin/mounts','/admin/nests'].forEach(lockPath);
    // Application API: semua akun yang sudah punya role (level >= 1).
    if (level < 1) lockPath('/admin/api');
    // Halaman Roles: Partner Panel (2) ke atas.
    if (level < 2) lockPath('/admin/roles');
    // Widget & pengumuman: Developer Panel (5) / Admin Utama.
    if (level < 5) lockPath('/admin/widgets');
    // Maintenance: Admin Utama saja.
    lockPath('/maintenance/admin');
  }
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', run);
  else run();
})();
</script>
{{-- THEME-ROLES-LOCK END --}}
'''
    if '</body>' in src:
        src = src.replace('</body>', block + '\n</body>', 1)
    else:
        src = src + block
    save(p, original, src)
    changes.append('layouts/admin.blade.php(gembok)')

print(','.join(changes) if changes else 'tidak ada (sudah ter-patch)')
PYEOF
)"
log "      $PATCH_COUNTS"

# ---------- .env ----------
log "[4/8] Set PANEL_MAIN_ADMIN_ID=$MAIN_ID..."
python3 - "$PANEL_DIR/.env" "$MAIN_ID" <<'PYEOF'
import sys
path, mid = sys.argv[1], sys.argv[2]
try:
    lines = open(path, encoding='utf-8').read().splitlines()
except OSError:
    lines = []
lines = [l for l in lines if not l.startswith('PANEL_MAIN_ADMIN_ID=')]
if lines and lines[-1].strip() != '':
    lines.append('')
lines.append(f'PANEL_MAIN_ADMIN_ID={mid}')
open(path, 'w', encoding='utf-8').write('\n'.join(lines) + '\n')
PYEOF

# ---------- migration + backfill ----------
DB_BEFORE_JSON=""
if [ "$PATCH_ONLY" != "1" ]; then
  DB_BEFORE_JSON="$(php "$PANEL_DIR/artisan" tinker --execute='
echo json_encode([
  "table" => Illuminate\Support\Facades\Schema::hasTable("panel_roles"),
  "role_col" => Illuminate\Support\Facades\Schema::hasColumn("users", "panel_role_id"),
  "creator_col" => Illuminate\Support\Facades\Schema::hasColumn("users", "creator_id"),
]);
' 2>/dev/null | tail -n 1)"
  log "[5/8] Migration..."
  SCHEMA_OK="$(php "$PANEL_DIR/artisan" tinker --execute='
echo (Illuminate\Support\Facades\Schema::hasTable("panel_roles")
  && Illuminate\Support\Facades\Schema::hasColumn("users", "panel_role_id")
  && Illuminate\Support\Facades\Schema::hasColumn("users", "creator_id")) ? "1" : "0";
' 2>/dev/null | tail -n 1)"
  # Skema pernah di-drop manual / oleh purge, tapi baris migrasi masih ada:
  # hapus catatan migrasi roles agar migrate menjalankannya lagi (idempoten).
  if [ "$SCHEMA_OK" != "1" ]; then
    php "$PANEL_DIR/artisan" tinker --execute='
Illuminate\Support\Facades\DB::table("migrations")->whereIn("migration", [
    "2026_12_07_000001_create_panel_roles_table",
    "2026_12_07_000002_add_panel_role_columns",
    "2026_12_10_000003_seed_business_developer_roles",
])->delete();
' >/dev/null 2>&1 || true
  fi
  php "$PANEL_DIR/artisan" migrate --force

  log "[6/8] Backfill role + repair user yatim..."
  BACKFILL_JSON="$(php "$PANEL_DIR/artisan" tinker --execute='
use Illuminate\Support\Facades\DB;
$main = (int) '"$MAIN_ID"';
$now = now();
foreach ([4 => "Business Panel", 5 => "Developer Panel"] as $level => $name) {
  if (!DB::table("panel_roles")->where("level", $level)->exists()) {
    DB::table("panel_roles")->insert([
      "name" => $name,
      "level" => $level,
      "is_system" => true,
      "created_at" => $now,
      "updated_at" => $now,
    ]);
  }
}
$orphan = DB::table("users")->where("root_admin", 0)->where("panel_role_id", ">", 0)->update(["panel_role_id" => 0]);
$backfill = DB::table("users")->where("root_admin", 1)->where("panel_role_id", 0)->where("id", "<>", $main)->update(["panel_role_id" => 1]);
$owner = DB::table("users")->where("id", $main)->update(["root_admin" => 1, "panel_role_id" => 5]);
echo json_encode(["orphan_cleared" => $orphan, "backfilled_level1" => $backfill, "owner_updated" => $owner]);
' 2>/dev/null | tail -n 1)"
  log "      $BACKFILL_JSON"
else
  DB_BEFORE_JSON='{"table":false,"role_col":false,"creator_col":false}'
  BACKFILL_JSON='{}'
fi
# Penanda skema roles milik installer. Dipakai --purge-roles supaya tetap
# bisa DROP walau install diulang setelah uninstall tanpa purge.
OWNED_MARKER="$PANEL_DIR/storage/app/.panel-roles-owned"
if [ "$PATCH_ONLY" != "1" ]; then
  OWNED_CHECK="$(php "$PANEL_DIR/artisan" tinker --execute='
$schema = Illuminate\Support\Facades\Schema::hasTable("panel_roles")
  && Illuminate\Support\Facades\Schema::hasColumn("users", "panel_role_id")
  && Illuminate\Support\Facades\Schema::hasColumn("panel_roles", "is_system");
$levels = Illuminate\Support\Facades\DB::table("panel_roles")
  ->whereIn("level", [1, 2, 3, 4, 5])->where("is_system", true)->count();
echo ($schema && $levels >= 5) ? "1" : "0";
' 2>/dev/null | tail -n 1)"
  if [ "$OWNED_CHECK" = "1" ]; then
    : > "$OWNED_MARKER"
  fi
fi

# ---------- permissions + cache ----------
log "[7/8] Permission + clear cache..."
WEBUSER="www-data"
id -u nginx >/dev/null 2>&1 && WEBUSER="nginx"
chown -R "$WEBUSER:$WEBUSER" \
  "$PANEL_DIR/app/Models" \
  "$PANEL_DIR/app/Support" \
  "$PANEL_DIR/app/Http/Middleware/Admin" \
  "$PANEL_DIR/app/Http/Controllers/Admin" \
  "$PANEL_DIR/resources/views/admin/roles" \
  "$PANEL_DIR/database/migrations" \
  "$PANEL_DIR/config/pterodactyl.php" \
  "$PANEL_DIR/.env" 2>/dev/null || true

php "$PANEL_DIR/artisan" config:clear >/dev/null 2>&1 || true
php "$PANEL_DIR/artisan" route:clear >/dev/null 2>&1 || true
php "$PANEL_DIR/artisan" view:clear >/dev/null 2>&1 || true
php "$PANEL_DIR/artisan" optimize:clear >/dev/null 2>&1 || true

# ---------- verify + state ----------
if [ "$PATCH_ONLY" != "1" ]; then
  log "[8/8] Verifikasi..."
  if php "$PANEL_DIR/artisan" route:list --path=admin/roles 2>/dev/null | grep -q 'admin.roles'; then
    log "      route admin.roles terdaftar"
  else
    warn "route admin.roles tidak terlihat — cek routes/admin.php"
  fi
  MID_CHECK="$(php "$PANEL_DIR/artisan" tinker --execute='echo Pterodactyl\Support\MainAdmin::id();' 2>/dev/null | tail -n 1)"
  [ "$MID_CHECK" = "$MAIN_ID" ] && log "      MainAdmin::id() = $MAIN_ID" || warn "MainAdmin::id() = $MID_CHECK (harus $MAIN_ID)"
fi

python3 - "$STATE" "$MAIN_ID" "$DB_BEFORE_JSON" "$BACKFILL_JSON" <<'PYEOF'
import json, sys, time
path, main_id, before, backfill = sys.argv[1:5]
data = {
    "main_admin_id": int(main_id),
    "installed_at": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
    "before": json.loads(before) if before else {},
    "backfill": json.loads(backfill) if backfill else {},
}
open(path, "w").write(json.dumps(data, indent=2) + "\n")
PYEOF

{
  for f in "${KNOWN_CREATED[@]:-}" "${CREATED[@]:-}"; do
    [ -n "$f" ] && printf '%s\n' "$f"
  done
  true
} | sort -u > "$MANIFEST"

trap - ERR

log ""
log "[✓] Roles + isolasi aktif."
log "    Developer Panel: ID $MAIN_ID"
log "    Level 1 Admin Panel    : user/server milik sendiri + user buatannya"
log "    Level 2 Partner Panel  : + bisa memberi role Level 1 lewat /admin/roles"
log "    Level 3 Owner Panel    : + bisa memberi role Level 1-2"
log "    Level 4 Business Panel : + bisa memberi role Level 1-3"
log "    Level 5 Developer Panel: kontrol penuh (khusus Admin Utama)"
log "    Admin Utama            : semua + kelola role"
log ""
warn "PENTING: isolasi aktif. Admin lama sekarang hanya melihat user/server buatannya."
warn "Kalau panel di-upgrade, jalankan ulang roles-install.sh (file inti bisa tertimpa)."
log "    Uninstall : sudo ./roles-uninstall.sh"
