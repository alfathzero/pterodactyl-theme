#!/usr/bin/env bash
# ============================================================
#  roles-uninstall.sh — cabut panel roles + isolasi
#
#  Default: file panel dikembalikan, DB + data role DIPERTAHANKAN.
#  Hapus DB juga:
#     sudo ./roles-uninstall.sh --yes --purge-roles
# ============================================================
set -euo pipefail

PANEL_DIR="${PANEL_DIR:-/var/www/pterodactyl}"
ASSUME_YES=0
DRY_RUN=0
PURGE=0

log()  { printf '%s\n' "$*"; }
warn() { printf '[!] %s\n' "$*" >&2; }
die()  { printf '[x] %s\n' "$*" >&2; exit 1; }

usage() {
  cat <<'EOF'
roles-uninstall.sh — cabut panel roles + isolasi
  --panel DIR      lokasi panel (default /var/www/pterodactyl)
  --purge-roles    drop tabel panel_roles + kolom yang dibuat installer
  --dry-run        cuma tampilkan rencana
  --yes            non-interaktif
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --panel) shift; [ $# -gt 0 ] || die "--panel butuh nilai"; PANEL_DIR="$1" ;;
    --purge-roles) PURGE=1 ;;
    --dry-run) DRY_RUN=1 ;;
    --yes|-y) ASSUME_YES=1 ;;
    --help|-h) usage; exit 0 ;;
    *) die "flag tidak dikenal: $1 (pakai --help)" ;;
  esac
  shift
done

[ "$(id -u)" -eq 0 ] || die "Jalankan sebagai root (sudo)."
PANEL_DIR="$(cd "$PANEL_DIR" 2>/dev/null && pwd)" || die "panel ga ketemu"
[ -f "$PANEL_DIR/artisan" ] || die "$PANEL_DIR bukan folder panel"
STATE="$PANEL_DIR/storage/app/.panel-roles-state.json"

log "[*] Panel : $PANEL_DIR"
log "[*] Mode  : $([ "$PURGE" = "1" ] && echo 'cabut file + DROP data role' || echo 'cabut file, data disimpan')"

if [ "$DRY_RUN" = "1" ]; then
  log "DRY-RUN: file *.bak-roles dikembalikan, modul roles dihapus."
  log "         route/file yang tidak punya backup akan dibersihkan via marker."
  [ "$PURGE" = "1" ] && log "         data panel_roles + kolom buatan installer akan di-drop."
  exit 0
fi

if [ "$ASSUME_YES" != "1" ]; then
  if [ -r /dev/tty ]; then
    printf 'Lanjut cabut roles? [y/N] '
    read -r answer < /dev/tty || answer=""
    case "$answer" in y|Y|yes|YES) ;; *) die "dibatalkan" ;; esac
  else
    die "bukan TTY. Jalankan ulang dengan --yes."
  fi
fi

# ---------- restore backups ----------
log "[1/4] Kembalikan file dari backup..."
RESTORED_LIST="$(mktemp)"
restored=0
while IFS= read -r bak; do
  [ -n "$bak" ] || continue
  f="${bak%.bak-roles}"
  cp -a "$bak" "$f"
  printf '%s\n' "$f" >> "$RESTORED_LIST"
  rm -f "$bak"
  restored=$((restored + 1))
done < <(find "$PANEL_DIR" -name '*.bak-roles' -type f 2>/dev/null)
log "      $restored file dikembalikan"

# ---------- profile-aware: jangan buang patch Foto Profil ----------
# Backup .bak-roles dibuat sebelum modul Foto Profil dipasang, jadi restore
# User.php ikut menghapus fillable avatar_path + accessor avatar_url. Upload
# tetap sukses, tapi avatar tidak tampil di dasbor/chat. Pasang ulang kalau
# modul profil masih ada.
if [ -f "$PANEL_DIR/routes/profile.php" ]; then
  log "      Foto Profil terdeteksi — pasang ulang patch User.php"
  python3 - "$PANEL_DIR/app/Models/User.php" <<'PYEOF'
import sys
p = sys.argv[1]
try:
    src = open(p, encoding='utf-8').read()
except OSError:
    sys.exit(0)
changed = False
if "'avatar_path'," not in src:
    anchor = "        'gravatar',\n        'root_admin',"
    if anchor in src:
        src = src.replace(anchor, "        'gravatar',\n        'avatar_path',\n        'root_admin',", 1)
        changed = True
if "getAvatarUrlAttribute" not in src:
    anchor = "    /**\n     * Default values for specific fields in the database.\n     */"
    if anchor in src:
        accessor = (
            "    /**\n"
            "     * URL foto profil (kalau ada) atau null.\n"
            "     */\n"
            "    public function getAvatarUrlAttribute(): ?string\n"
            "    {\n"
            "        if (!$this->avatar_path) {\n"
            "            return null;\n"
            "        }\n"
            "        return '/profile/avatar/' . (int) $this->id . '?v=' . substr((string) $this->updated_at, -8);\n"
            "    }\n\n"
            "    /**\n"
            "     * Default values for specific fields in the database.\n"
            "     */"
        )
        src = src.replace(anchor, accessor, 1)
        changed = True
if changed:
    open(p, 'w', encoding='utf-8').write(src)
    print("      User.php: patch Foto Profil dipasang ulang")
else:
    print("      User.php: patch Foto Profil sudah ada")
PYEOF
fi

# ---------- bersihkan sisa patch untuk file tanpa backup ----------
log "[2/4] Bersihkan sisa patch..."
python3 - "$PANEL_DIR" <<'PYEOF'
import os, re, sys
panel = sys.argv[1]

def path(rel): return os.path.join(panel, rel)
def read(rel):
    p = path(rel)
    try: return p, open(p, encoding='utf-8').read()
    except OSError: return p, None
def save(p, src, new):
    if src is not None and new != src:
        open(p, 'w', encoding='utf-8').write(new)

# User.php / Server.php trait
for rel, trait in [
    ('app/Models/User.php', 'HasPanelRole'),
    ('app/Models/Server.php', 'HasPanelServerIsolation'),
]:
    p, src = read(rel)
    if src is None: continue
    new = re.sub(r'\n[ \t]*use \\Pterodactyl\\Models\\Concerns\\' + trait + r';\n', '\n', src)
    save(p, src, new)

# RouteServiceProvider guard
p, src = read('app/Providers/RouteServiceProvider.php')
if src is not None:
    new = re.sub(r',\s*\\Pterodactyl\\Http\\Middleware\\Admin\\AdminRoleGuard::class', '', src)
    save(p, src, new)

# routes/admin.php marker block (instalasi bersih)
p, src = read('routes/admin.php')
if src is not None:
    new = re.sub(r'\n?/\* PANEL-ROLES START.*?/\* PANEL-ROLES END \*/\n?', '\n', src, flags=re.S)
    save(p, src, new)

# Service gates
for rel, needle, pattern in [
    ('app/Services/Users/UserCreationService.php', 'PanelRoleGate::beforeCreate',
     r'\n[ \t]*\\Pterodactyl\\Support\\PanelRoleGate::beforeCreate\(\$data\);\n'),
    ('app/Services/Users/UserUpdateService.php', 'PanelRoleGate::beforeUpdate',
     r'\n[ \t]*\\Pterodactyl\\Support\\PanelRoleGate::beforeUpdate\(\$user, \$data\);\n'),
    ('app/Http/Controllers/Admin/UserController.php', 'PanelRoleGate::beforeView',
     r'\n[ \t]*\\Pterodactyl\\Support\\PanelRoleGate::beforeView\(\$user\);\n'),
    ('app/Http/Controllers/Admin/UserController.php', 'PanelRoleGate::beforeDelete',
     r'\n[ \t]*\\Pterodactyl\\Support\\PanelRoleGate::beforeDelete\(\$user\);\n'),
    ('app/Http/Controllers/Admin/Servers/CreateServerController.php', 'PanelRoleGate::beforeServerCreate',
     r'\n[ \t]*\\Pterodactyl\\Support\\PanelRoleGate::beforeServerCreate\(\$data\);\n'),
    ('app/Http/Controllers/Admin/Servers/ServerTransferController.php', 'PanelRoleGate::beforeServerTransfer',
     r'\n[ \t]*\\Pterodactyl\\Support\\PanelRoleGate::beforeServerTransfer\(\);\n'),
]:
    p, src = read(rel)
    if src is None: continue
    if needle in src:
        save(p, src, re.sub(pattern, '\n', src))

# gate update owner server (blok if + pemanggilan)
p, src = read('app/Http/Controllers/Admin/ServersController.php')
if src is not None and 'PanelRoleGate::beforeServerUpdate' in src:
    new = re.sub(
        r'\n[ \t]*if \(\$request->filled\(\'owner_id\'\)\).*?PanelRoleGate::beforeServerUpdate\(\$request->only\(\'owner_id\'\)\);\n[ \t]*\}[ \t]*\n',
        '\n', src, flags=re.S)
    save(p, src, new)
PYEOF

# ---------- hapus modul ----------
log "[3/4] Hapus modul roles..."
for f in \
  app/Models/Concerns/HasPanelRole.php \
  app/Models/Concerns/HasPanelServerIsolation.php \
  app/Models/PanelRole.php \
  app/Support/MainAdmin.php \
  app/Support/PanelRoleGate.php \
  app/Http/Middleware/Admin/AdminRoleGuard.php \
  app/Http/Controllers/Admin/RoleController.php
do
  if ! grep -qxF "$PANEL_DIR/$f" "$RESTORED_LIST" 2>/dev/null; then
    rm -f "$PANEL_DIR/$f"
  fi
done
if ! grep -qF "$PANEL_DIR/resources/views/admin/roles/" "$RESTORED_LIST" 2>/dev/null; then
  rm -rf "$PANEL_DIR/resources/views/admin/roles"
fi
rmdir "$PANEL_DIR/app/Models/Concerns" 2>/dev/null || true
rm -f "$RESTORED_LIST"

# .env: hanya buang baris milik roles, jangan sentuh variabel lain
if [ -f "$PANEL_DIR/.env" ]; then
  sed -i '/^PANEL_MAIN_ADMIN_ID=/d' "$PANEL_DIR/.env"
fi

# migration files dibiarkan supaya data bisa di-purge / di-rollback nanti

# ---------- purge DB (opsional) ----------
if [ "$PURGE" = "1" ]; then
  log "[4/4] Drop data role + kolom buatan installer..."
  if [ ! -f "$STATE" ] && [ ! -f "$PANEL_DIR/storage/app/.panel-roles-owned" ]; then
    warn "state file tidak ada — tidak berani drop kolom. Hapus manual kalau yakin."
  else
    php "$PANEL_DIR/artisan" tinker --execute='
$statePath = storage_path("app/.panel-roles-state.json");
$state = file_exists($statePath) ? (json_decode(file_get_contents($statePath), true) ?: []) : [];
$before = $state["before"] ?? [];
$owned = file_exists(storage_path("app/.panel-roles-owned"));
if (!($before["table"] ?? false) || $owned) {
    Illuminate\Support\Facades\Schema::dropIfExists("panel_roles");
    @unlink(storage_path("app/.panel-roles-owned"));
    echo "panel_roles dropped\n";
} else {
    echo "panel_roles dipertahankan (sudah ada sebelum install)\n";
}
if ((!($before["role_col"] ?? false) || $owned) && Illuminate\Support\Facades\Schema::hasColumn("users", "panel_role_id")) {
    Illuminate\Support\Facades\Schema::table("users", function ($t) { $t->dropColumn("panel_role_id"); });
    echo "users.panel_role_id dropped\n";
}
if ((!($before["creator_col"] ?? false) || $owned) && Illuminate\Support\Facades\Schema::hasColumn("users", "creator_id")) {
    Illuminate\Support\Facades\Schema::table("users", function ($t) { $t->dropColumn("creator_id"); });
    echo "users.creator_id dropped\n";
}
Illuminate\Support\Facades\DB::table("migrations")->whereIn("migration", [
    "2026_12_07_000001_create_panel_roles_table",
    "2026_12_07_000002_add_panel_role_columns",
    "2026_12_10_000003_seed_business_developer_roles",
])->delete();
echo "catatan migrasi roles dibersihkan\n";
'
  fi
else
  log "[4/4] Data role dipertahankan (pakai --purge-roles untuk hapus)."
fi

rm -f "$STATE"
rm -f "$PANEL_DIR/storage/app/.panel-roles-created"
WEBUSER="www-data"
id -u nginx >/dev/null 2>&1 && WEBUSER="nginx"
chown -R "$WEBUSER:$WEBUSER" "$PANEL_DIR/app" "$PANEL_DIR/routes" "$PANEL_DIR/config" "$PANEL_DIR/.env" 2>/dev/null || true
php "$PANEL_DIR/artisan" config:clear >/dev/null 2>&1 || true
php "$PANEL_DIR/artisan" route:clear >/dev/null 2>&1 || true
php "$PANEL_DIR/artisan" view:clear >/dev/null 2>&1 || true
php "$PANEL_DIR/artisan" optimize:clear >/dev/null 2>&1 || true

log ""
log "[✓] Roles dicabut. Hard refresh /admin."
[ "$PURGE" = "1" ] || log "    Data role masih ada. Hapus permanen: --purge-roles"
