#!/usr/bin/env bash
# ============================================================
#  Maintenance Mode installer (pterodactyl-theme)
#
#  Pasang setelah tema / modul lain:
#     sudo ./maintenance-install.sh
#  Panel di folder lain:
#     sudo PANEL_DIR=/var/www/panel ./maintenance-install.sh
#
#  Hasil:
#    - halaman /maintenance (gelap, animasi, progress)
#    - halaman /maintenance/admin (setting info)
#    - login admin tersembunyi di halaman maintenance
#    - middleware lock untuk web + API panel (Wings tetap hidup)
#
#  Default status NONAKTIF. Nyalakan lewat halaman setting atau
#  ./maintenance.sh on
#
#  Aman: file panel yang disentuh dibackup ke *.bak-maintenance
#  dan dikembalikan otomatis kalau install gagal.
# ============================================================
set -euo pipefail

PANEL_DIR="${PANEL_DIR:-/var/www/pterodactyl}"
REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
DRY_RUN=0
MAIN_ADMIN_ID=""

log()  { printf '%s\n' "$*"; }
warn() { printf '[!] %s\n' "$*" >&2; }
die()  { printf '[x] %s\n' "$*" >&2; exit 1; }

while [ $# -gt 0 ]; do
  case "$1" in
    --main-admin-id) shift; [ $# -gt 0 ] || die "--main-admin-id butuh nilai"; MAIN_ADMIN_ID="$1" ;;
    --main-admin-id=*) MAIN_ADMIN_ID="${1#*=}" ;;
    --dry-run) DRY_RUN=1 ;;
    --help|-h)
      cat <<'EOF'
maintenance-install.sh
  --main-admin-id N  ID Admin Utama / Developer Panel (bypass maintenance)
  --dry-run          tampilkan rencana, tidak mengubah apa pun
  --help             bantuan ini
Env:
  PANEL_DIR          lokasi panel (default /var/www/pterodactyl)
EOF
      exit 0
      ;;
    *) die "Flag tidak dikenal: $1" ;;
  esac
  shift
done

[ "$(id -u)" -eq 0 ] || die "Jalankan sebagai root (sudo)."
[ -f "$PANEL_DIR/artisan" ] || die "Panel tidak ditemukan di $PANEL_DIR (pakai PANEL_DIR=/folder/panel)."
[ -f "$REPO_DIR/maintenance/routes/maintenance.php" ] || die "Folder maintenance/ tidak ada — git pull dulu."

WEBUSER="www-data"
id -u nginx >/dev/null 2>&1 && WEBUSER="nginx"

KERNEL="$PANEL_DIR/app/Http/Kernel.php"
ROUTE_PROVIDER="$PANEL_DIR/app/Providers/RouteServiceProvider.php"
ADMIN_LAYOUT="$PANEL_DIR/resources/views/layouts/admin.blade.php"
STATE_JSON="$PANEL_DIR/storage/app/maintenance.json"

if [ -z "$MAIN_ADMIN_ID" ]; then
  MAIN_ADMIN_ID="$(grep -oP '^PANEL_MAIN_ADMIN_ID=\K[0-9]+' "$PANEL_DIR/.env" 2>/dev/null | head -1 || true)"
fi
if [ -z "$MAIN_ADMIN_ID" ]; then
  MAIN_ADMIN_ID="$(grep -oP "'panel_main_admin_id'\s*=>\s*(?:\(int\)\s*)?\K[0-9]+" "$PANEL_DIR/config/pterodactyl.php" 2>/dev/null | head -1 || true)"
fi
if [ -z "$MAIN_ADMIN_ID" ]; then
  MAIN_ADMIN_ID="$(grep -oP "'main_admin_id'\s*=>\s*(?:\(int\)\s*)?\K[0-9]+" "$PANEL_DIR/config/pterodactyl.php" 2>/dev/null | head -1 || true)"
fi
case "$MAIN_ADMIN_ID" in
  ''|*[!0-9]*) die "ID Admin Utama tidak valid. Pakai --main-admin-id N." ;;
esac
[ "$MAIN_ADMIN_ID" -gt 0 ] || die "ID Admin Utama wajib > 0. Pakai --main-admin-id N."

log "[*] Panel      : $PANEL_DIR"
log "[*] Theme repo : $REPO_DIR"
log "[*] Web user   : $WEBUSER"
log "[*] Admin ID   : $MAIN_ADMIN_ID"
log ""

if [ "$DRY_RUN" -eq 1 ]; then
  log "[dry-run] Akan menyalin modul maintenance ke panel."
  log "[dry-run] Akan patch:"
  log "          - app/Http/Kernel.php (web + api group)"
  log "          - app/Providers/RouteServiceProvider.php (daftar route)"
  log "          - resources/views/layouts/admin.blade.php (menu sidebar)"
  log "[dry-run] Akan membuat storage/app/maintenance.json (status nonaktif)."
  log "[dry-run] Tidak ada file yang diubah."
  exit 0
fi

CREATED=()

backup() {
  local file="$1"
  [ -f "$file" ] || return 0
  [ -f "$file.bak-maintenance" ] || cp -a "$file" "$file.bak-maintenance"
}

rollback() {
  warn "Install gagal — mengembalikan file panel."
  for file in "$KERNEL" "$ROUTE_PROVIDER" "$ADMIN_LAYOUT"; do
    if [ -f "$file.bak-maintenance" ]; then
      cp -a "$file.bak-maintenance" "$file" || true
    fi
  done
  for file in "${CREATED[@]:-}"; do
    [ -n "$file" ] && rm -f "$file" || true
  done
  rm -rf "$PANEL_DIR/resources/views/maintenance" 2>/dev/null || true
  true
}

trap 'rc=$?; if [ "$rc" -ne 0 ]; then rollback; fi' EXIT

log "[1/6] Backup file panel"
backup "$KERNEL"
backup "$ROUTE_PROVIDER"
backup "$ADMIN_LAYOUT"

log "[2/6] Copy modul maintenance"
mkdir -p \
  "$PANEL_DIR/app/Support" \
  "$PANEL_DIR/app/Http/Middleware" \
  "$PANEL_DIR/app/Http/Controllers" \
  "$PANEL_DIR/resources/views/maintenance" \
  "$PANEL_DIR/routes" \
  "$PANEL_DIR/storage/app"

copy_file() {
  local src="$1" dst="$2"
  cp "$src" "$dst"
  CREATED+=("$dst")
}

copy_file "$REPO_DIR/maintenance/app/Support/MaintenanceState.php" \
  "$PANEL_DIR/app/Support/MaintenanceState.php"
copy_file "$REPO_DIR/maintenance/app/Http/Middleware/MaintenanceLock.php" \
  "$PANEL_DIR/app/Http/Middleware/MaintenanceLock.php"
copy_file "$REPO_DIR/maintenance/app/Http/Controllers/MaintenanceController.php" \
  "$PANEL_DIR/app/Http/Controllers/MaintenanceController.php"
copy_file "$REPO_DIR/maintenance/app/Http/Controllers/MaintenanceAdminController.php" \
  "$PANEL_DIR/app/Http/Controllers/MaintenanceAdminController.php"
copy_file "$REPO_DIR/maintenance/resources/views/maintenance/index.blade.php" \
  "$PANEL_DIR/resources/views/maintenance/index.blade.php"
copy_file "$REPO_DIR/maintenance/resources/views/maintenance/admin.blade.php" \
  "$PANEL_DIR/resources/views/maintenance/admin.blade.php"
copy_file "$REPO_DIR/maintenance/routes/maintenance.php" \
  "$PANEL_DIR/routes/maintenance.php"

log "[3/6] Patch app/Http/Kernel.php"
python3 - "$KERNEL" <<'PYEOF'
import sys

path = sys.argv[1]
src = open(path).read()

if "Pterodactyl\\Http\\Middleware\\MaintenanceLock" in src and "MaintenanceLock::class" in src:
    print("      Kernel sudah dipatch.")
    sys.exit(0)

if "use Pterodactyl\\Http\\Middleware\\MaintenanceLock;" not in src:
    anchor = "use Pterodactyl\\Http\\Middleware\\LanguageMiddleware;"
    if anchor not in src:
        sys.exit("anchor import LanguageMiddleware tidak ditemukan")
    src = src.replace(anchor, anchor + "\nuse Pterodactyl\\Http\\Middleware\\MaintenanceLock;", 1)

# web group: setelah StartSession (session sudah siap untuk cek admin bypass)
needle = "StartSession::class,"
idx = src.find(needle)
if idx < 0:
    sys.exit("anchor StartSession tidak ditemukan")
insert_at = idx + len(needle)
tail = src[insert_at:insert_at + 80]
if "MaintenanceLock::class" not in tail:
    src = src[:insert_at] + "\n            MaintenanceLock::class," + src[insert_at:]

# api group: paling depan supaya API panel langsung 503
needle = "'api' => ["
idx = src.find(needle)
if idx < 0:
    sys.exit("anchor group api tidak ditemukan")
insert_at = idx + len(needle)
tail = src[insert_at:insert_at + 80]
if "MaintenanceLock::class" not in tail:
    src = src[:insert_at] + "\n            MaintenanceLock::class," + src[insert_at:]

open(path, "w").write(src)
print("      Kernel dipatch.")
PYEOF

log "[4/6] Patch RouteServiceProvider.php"
python3 - "$ROUTE_PROVIDER" <<'PYEOF'
import sys

path = sys.argv[1]
src = open(path).read()

if "routes/maintenance.php" in src:
    print("      Route provider sudah dipatch.")
    sys.exit(0)

anchor = "$this->routes(function () {"
idx = src.find(anchor)
if idx < 0:
    sys.exit("anchor $this->routes tidak ditemukan")

insert_at = idx + len(anchor)
line = "\n            Route::middleware('web')->group(base_path('routes/maintenance.php'));"
src = src[:insert_at] + line + src[insert_at:]
open(path, "w").write(src)
print("      Route provider dipatch.")
PYEOF

log "[5/6] Patch sidebar admin"
python3 - "$ADMIN_LAYOUT" <<'PYEOF'
import sys

path = sys.argv[1]
src = open(path).read()

if "MAINTENANCE-MENU START" in src:
    print("      Sidebar sudah dipatch.")
    sys.exit(0)

anchor = '<ul class="sidebar-menu">'
idx = src.find(anchor)
if idx < 0:
    sys.exit("anchor sidebar-menu tidak ditemukan")

block = '''
                        <!-- MAINTENANCE-MENU START (pterodactyl-theme) -->
                        @if(auth()->check() && \\Pterodactyl\\Support\\MaintenanceState::isAdmin(auth()->user()))
                        <li class="{{ str_starts_with((string) Route::currentRouteName(), 'maintenance.') ? 'active' : '' }}">
                            <a href="{{ route('maintenance.admin') }}">
                                <i class="fa fa-power-off"></i> <span>Maintenance</span>
                            </a>
                        </li>
                        @endif
                        <!-- MAINTENANCE-MENU END -->'''

src = src[:idx + len(anchor)] + block + src[idx + len(anchor):]
open(path, "w").write(src)
print("      Sidebar dipatch.")
PYEOF

log "[6/6] Buat state + validasi"
if [ ! -f "$STATE_JSON" ]; then
  cat > "$STATE_JSON" <<JSONEOF
{
    "enabled": false,
    "title": "Maintenance",
    "message": "Website sedang dalam pemeliharaan, kembali lagi nanti.",
    "badge": "PEMELIHARAAN",
    "brand": "Pterodactyl",
    "progress": 60,
    "eta": "",
    "admin_ids": [$MAIN_ADMIN_ID],
    "allow_ips": []
}
JSONEOF
  CREATED+=("$STATE_JSON")
  log "      State default dibuat (nonaktif)."
else
  log "      State sudah ada — isi dipertahankan."
  php -r '
$path = $argv[1];
$main = (int) $argv[2];
$data = json_decode((string) @file_get_contents($path), true);
if (!is_array($data)) { $data = []; }
$ids = array_values(array_unique(array_filter(array_map("intval", (array) ($data["admin_ids"] ?? [])))));
if (!in_array($main, $ids, true)) { $ids[] = $main; }
$data["admin_ids"] = $ids;
file_put_contents($path, json_encode($data, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE) . "\n", LOCK_EX);
' "$STATE_JSON" "$MAIN_ADMIN_ID"
fi

for phpfile in \
  "$PANEL_DIR/app/Support/MaintenanceState.php" \
  "$PANEL_DIR/app/Http/Middleware/MaintenanceLock.php" \
  "$PANEL_DIR/app/Http/Controllers/MaintenanceController.php" \
  "$PANEL_DIR/app/Http/Controllers/MaintenanceAdminController.php" \
  "$PANEL_DIR/routes/maintenance.php" \
  "$KERNEL" \
  "$ROUTE_PROVIDER"; do
  php -l "$phpfile" >/dev/null || die "PHP syntax error: $phpfile"
done
log "      Syntax PHP OK."

chown "$WEBUSER:$WEBUSER" \
  "$PANEL_DIR/app/Support/MaintenanceState.php" \
  "$PANEL_DIR/app/Http/Middleware/MaintenanceLock.php" \
  "$PANEL_DIR/app/Http/Controllers/MaintenanceController.php" \
  "$PANEL_DIR/app/Http/Controllers/MaintenanceAdminController.php" \
  "$PANEL_DIR/resources/views/maintenance/index.blade.php" \
  "$PANEL_DIR/resources/views/maintenance/admin.blade.php" \
  "$PANEL_DIR/routes/maintenance.php" \
  "$STATE_JSON" 2>/dev/null || true

if ls "$PANEL_DIR"/bootstrap/cache/routes-*.php >/dev/null 2>&1; then
  log "      Membersihkan route cache..."
  (cd "$PANEL_DIR" && runuser -u "$WEBUSER" -- php artisan route:clear >/dev/null 2>&1) || true
fi

(cd "$PANEL_DIR" && runuser -u "$WEBUSER" -- php artisan view:clear >/dev/null 2>&1) || true

trap - EXIT

log ""
log "[+] Maintenance mode terpasang. Status: NONAKTIF."
log "    Halaman    : https://panel-kamu/maintenance"
log "    Setting    : https://panel-kamu/maintenance/admin"
log "    Admin bypass: ID $MAIN_ADMIN_ID"
log ""
log "    Nyalakan  : sudo $REPO_DIR/maintenance.sh on"
log "    Matikan   : sudo $REPO_DIR/maintenance.sh off"
log "    Status    : sudo $REPO_DIR/maintenance.sh status"
log ""
warn "Wings /api/remote tidak pernah diblok, server tetap online."
