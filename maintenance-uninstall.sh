#!/usr/bin/env bash
# ============================================================
#  Maintenance Mode uninstaller (pterodactyl-theme)
#
#  Hapus modul + kembalikan file panel dari *.bak-maintenance.
#  Data info maintenance TIDAK dihapus kecuali pakai --purge.
#
#     sudo ./maintenance-uninstall.sh
#     sudo ./maintenance-uninstall.sh --purge
# ============================================================
set -euo pipefail

PANEL_DIR="${PANEL_DIR:-/var/www/pterodactyl}"
PURGE=0

log()  { printf '%s\n' "$*"; }
warn() { printf '[!] %s\n' "$*" >&2; }
die()  { printf '[x] %s\n' "$*" >&2; exit 1; }

for arg in "$@"; do
  case "$arg" in
    --purge) PURGE=1 ;;
    --help|-h)
      cat <<'EOF'
maintenance-uninstall.sh
  --purge   hapus juga storage/app/maintenance.json
  --help    bantuan ini
EOF
      exit 0
      ;;
    *) die "Flag tidak dikenal: $arg" ;;
  esac
done

[ "$(id -u)" -eq 0 ] || die "Jalankan sebagai root (sudo)."
[ -f "$PANEL_DIR/artisan" ] || die "Panel tidak ditemukan di $PANEL_DIR."

WEBUSER="www-data"
id -u nginx >/dev/null 2>&1 && WEBUSER="nginx"

KERNEL="$PANEL_DIR/app/Http/Kernel.php"
ROUTE_PROVIDER="$PANEL_DIR/app/Providers/RouteServiceProvider.php"
ADMIN_LAYOUT="$PANEL_DIR/resources/views/layouts/admin.blade.php"
STATE_JSON="$PANEL_DIR/storage/app/maintenance.json"

log "[*] Panel: $PANEL_DIR"

restore_or_strip() {
  local file="$1"
  local mode="$2"

  if [ ! -f "$file" ]; then
    return 0
  fi

  if [ -f "$file.bak-maintenance" ]; then
    cp -a "$file.bak-maintenance" "$file"
    rm -f "$file.bak-maintenance"
    log "    Restore: ${file#$PANEL_DIR/}"
    return 0
  fi

  log "    Tanpa backup, strip patch: ${file#$PANEL_DIR/}"
  python3 - "$file" "$mode" <<'PYEOF'
import sys

path, mode = sys.argv[1], sys.argv[2]
src = open(path).read()

if mode == "kernel":
    src = src.replace("\nuse Pterodactyl\\Http\\Middleware\\MaintenanceLock;", "")
    src = src.replace("            MaintenanceLock::class,\n", "")
    src = src.replace("            MaintenanceLock::class,\r\n", "")
elif mode == "provider":
    src = src.replace("\n            Route::middleware('web')->group(base_path('routes/maintenance.php'));", "")
    src = src.replace("\r\n            Route::middleware('web')->group(base_path('routes/maintenance.php'));", "")
elif mode == "sidebar":
    start = "<!-- MAINTENANCE-MENU START (pterodactyl-theme) -->"
    end = "<!-- MAINTENANCE-MENU END -->"
    if start in src and end in src:
        head, rest = src.split(start, 1)
        _, tail = rest.split(end, 1)
        src = head.rstrip() + "\n" + tail.lstrip("\n")

open(path, "w").write(src)
PYEOF
}

log "[1/4] Kembalikan file panel"
restore_or_strip "$KERNEL" kernel
restore_or_strip "$ROUTE_PROVIDER" provider
restore_or_strip "$ADMIN_LAYOUT" sidebar

log "[2/4] Hapus modul"
rm -f \
  "$PANEL_DIR/app/Support/MaintenanceState.php" \
  "$PANEL_DIR/app/Http/Middleware/MaintenanceLock.php" \
  "$PANEL_DIR/app/Http/Controllers/MaintenanceController.php" \
  "$PANEL_DIR/app/Http/Controllers/MaintenanceAdminController.php" \
  "$PANEL_DIR/routes/maintenance.php"
rm -rf "$PANEL_DIR/resources/views/maintenance"

if [ "$PURGE" -eq 1 ]; then
  log "[3/4] Purge state maintenance"
  rm -f "$STATE_JSON"
else
  log "[3/4] State disimpan (pakai --purge untuk hapus)"
fi

log "[4/4] Bersihkan cache"
if [ -f "$KERNEL" ]; then
  php -l "$KERNEL" >/dev/null || warn "Syntax Kernel perlu dicek manual."
fi
if [ -f "$ROUTE_PROVIDER" ]; then
  php -l "$ROUTE_PROVIDER" >/dev/null || warn "Syntax RouteServiceProvider perlu dicek manual."
fi

if ls "$PANEL_DIR"/bootstrap/cache/routes-*.php >/dev/null 2>&1; then
  (cd "$PANEL_DIR" && runuser -u "$WEBUSER" -- php artisan route:clear >/dev/null 2>&1) || true
fi
(cd "$PANEL_DIR" && runuser -u "$WEBUSER" -- php artisan view:clear >/dev/null 2>&1) || true

log "[+] Maintenance mode dihapus."
if [ "$PURGE" -eq 0 ]; then
  log "    Info maintenance tetap di $STATE_JSON"
fi
