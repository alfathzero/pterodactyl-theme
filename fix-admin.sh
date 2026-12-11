#!/usr/bin/env bash
# ============================================================
#  fix-admin.sh — bersihin sisa tema dari layout /admin
#
#  Dipakai kalau /admin 500 setelah install/uninstall tema.
#  Yang dibuang: menu widget, orb/chat/config di admin, route
#  widget admin, dan TrackVisitor di Kernel.
#
#     sudo ./fix-admin.sh
#     sudo PANEL_DIR=/var/www/panel ./fix-admin.sh
# ============================================================
set -euo pipefail

PANEL_DIR="${PANEL_DIR:-/var/www/pterodactyl}"
ADMIN="$PANEL_DIR/resources/views/layouts/admin.blade.php"
ADMIN_ROUTES="$PANEL_DIR/routes/admin.php"
KERNEL="$PANEL_DIR/app/Http/Kernel.php"

[ "$(id -u)" -eq 0 ] || { echo "[!] Jalankan sebagai root (sudo)."; exit 1; }

# deteksi panel kalau bukan di lokasi default
if [ ! -f "$PANEL_DIR/artisan" ]; then
  CANDIDATES="$(find /var/www -maxdepth 2 -name artisan -type f 2>/dev/null | sed 's:/artisan$::' || true)"
  COUNT="$(printf '%s\n' "$CANDIDATES" | grep -c . || true)"
  if [ "$COUNT" = "1" ]; then
    PANEL_DIR="$CANDIDATES"
    ADMIN="$PANEL_DIR/resources/views/layouts/admin.blade.php"
    ADMIN_ROUTES="$PANEL_DIR/routes/admin.php"
    KERNEL="$PANEL_DIR/app/Http/Kernel.php"
  fi
fi

[ -f "$PANEL_DIR/artisan" ] || { echo "[!] Panel ga ketemu: $PANEL_DIR"; exit 1; }
[ -f "$ADMIN" ] || { echo "[!] Layout admin ga ketemu: $ADMIN"; exit 1; }

echo "[*] Panel: $PANEL_DIR"

python3 - "$ADMIN" "$ADMIN_ROUTES" "$KERNEL" <<'PYEOF'
import re, sys

admin, admin_routes, kernel = sys.argv[1:4]

def read(path):
    try:
        return open(path).read()
    except OSError:
        return None

def save(path, old, new):
    if new is not None and new != old:
        open(path, "w").write(new)
        return True
    return False

# 1) admin layout: menu, orb/chat/config, blok ber-marker maupun lama
src = read(admin)
changed = []
if src is not None:
    new = src
    for pat in [
        r"[ \t]*<!-- THEME-ADMIN-CSS START.*?<!-- THEME-ADMIN-CSS END -->\n?",
        r"[ \t]*<!-- THEME-ADMIN-JS START.*?<!-- THEME-ADMIN-JS END -->\n?",
        r"[ \t]*<!-- WIDGETS-MENU START.*?<!-- WIDGETS-MENU END -->\n?",
        r"[ \t]*<!-- MAINTENANCE-MENU START.*?<!-- MAINTENANCE-MENU END -->\n?",
        r"[ \t]*\{\{--\s*THEME-ROLES-LOCK START\s*--\}\}.*?\{\{--\s*THEME-ROLES-LOCK END\s*--\}\}\n?",
        r"[ \t]*<li[^>]*>(?:(?!</li>).)*?admin\.widgets(?:(?!</li>).)*?</li>\n?",
        r"[ \t]*\{\{--\s*orb menu.*?--\}\}\n?",
        r"[ \t]*<link[^>]*/assets/custom-(?:orb|chat)\.css[^>]*>\n?",
        r"[ \t]*<script[^>]*/assets/custom-(?:orb|chat)\.js[^>]*></script>\n?",
        r"[ \t]*<script[^>]*/assets/custom-theme-config\.js[^>]*></script>\n?",
    ]:
        new = re.sub(pat, "", new, flags=re.S)
    if save(admin, src, new):
        changed.append("layout admin")

# 2) route admin widget
src = read(admin_routes)
if src is not None:
    new = re.sub(r"[ \t]*/\* WIDGETS START.*?/\* WIDGETS END \*/\n?", "", src, flags=re.S)
    if save(admin_routes, src, new):
        changed.append("route widget")

# 3) TrackVisitor di Kernel (kalau file kelasnya udah nggak ada)
src = read(kernel)
if src is not None:
    new = re.sub(r"\n[ \t]*use Pterodactyl\\Http\\Middleware\\TrackVisitor;", "", src)
    new = re.sub(r"\n[ \t]*TrackVisitor::class,", "", new)
    if save(kernel, src, new):
        changed.append("TrackVisitor")

if changed:
    print("[*] Dibersihkan: " + ", ".join(changed))
else:
    print("[*] Nggak ada sisa tema di layout admin — aman")
PYEOF

WEBUSER="www-data"
id -u nginx >/dev/null 2>&1 && WEBUSER="nginx"

php "$PANEL_DIR/artisan" view:clear >/dev/null 2>&1 || true
php "$PANEL_DIR/artisan" route:clear >/dev/null 2>&1 || true
php "$PANEL_DIR/artisan" config:clear >/dev/null 2>&1 || true
chown -R "$WEBUSER:$WEBUSER" \
  "$PANEL_DIR/resources/views/layouts" \
  "$PANEL_DIR/routes" \
  "$PANEL_DIR/app/Http/Kernel.php" 2>/dev/null || true

echo "[✓] Selesai. Coba buka /admin lagi (hard refresh)."
