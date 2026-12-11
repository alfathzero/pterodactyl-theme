#!/usr/bin/env bash
# ============================================================
#  quick-install.sh — installer instan pterodactyl-theme
#  (pin tag + verifikasi SHA256 + dry-run + rollback)
#
#  Pakai:
#    curl -fsSL https://raw.githubusercontent.com/alfathzero/\
#pterodactyl-theme/v1.1.15/quick-install.sh -o /tmp/pti.sh
#    bash /tmp/pti.sh --dry-run
#    sudo bash /tmp/pti.sh --yes
#
#  Flag:
#    --panel DIR        lokasi panel (default /var/www/pterodactyl)
#    --ref REF          tag/commit yang dipakai (default v1.1.15)
#    --edge             pakai branch main (tanpa jaminan stabil)
#    --sha256 HASH      cek sha256 tarball manual (opsional)
#    --no-verify        lewati verifikasi SHA256SUMS
#    --dry-run          cuma tampilkan rencana, tidak mengubah apa pun
#    --yes              non-interaktif (wajib kalau bukan TTY)
#    --skip-music --skip-leaderboard --skip-widgets
#    --no-chat          jangan pasang Chat Room (ikut default)
#    --profile          pasang Foto Profil (default; skip: --no-profile)
#    --roles            pasang Panel Roles + isolasi (wajib --main-admin-id)
#    --main-admin-id N  ID user Developer Panel / Admin Utama
#    --help
#
#  Aman: kalau install gagal di tengah, file panel yang tersentuh
#  dikembalikan dari snapshot sementara.
# ============================================================
set -euo pipefail

REPO="alfathzero/pterodactyl-theme"
DEFAULT_REF="v1.1.15"
DEFAULT_PANEL="/var/www/pterodactyl"
MIN_PANEL="1.11.0"
MIN_PHP="8.0.0"

REF="$DEFAULT_REF"
PANEL="${PANEL_DIR:-$DEFAULT_PANEL}"
DRY_RUN=0
ASSUME_YES=0
NO_VERIFY=0
SHA256_EXPECT=""
DO_CHAT=0
NO_CHAT=0
DO_PROFILE=1   # Foto Profil ikut default (all-in-one); --no-profile untuk skip
DO_ROLES=0
MAIN_ADMIN_ID=""
SKIP_MUSIC="${SKIP_MUSIC:-0}"
SKIP_LEADERBOARD="${SKIP_LEADERBOARD:-0}"
SKIP_WIDGETS="${SKIP_WIDGETS:-0}"
SKIP_MAINTENANCE="${SKIP_MAINTENANCE:-0}"
DO_ALL=0
THEME_ONLY=0
MODE_SET=0
SHOP_URL=""
SHOP_URL_SET=0

log()  { printf '%s\n' "$*"; }
warn() { printf '[!] %s\n' "$*" >&2; }
die()  { printf '[x] %s\n' "$*" >&2; exit 1; }

validate_shop() {
  case "$1" in
    http://*|https://*) ;;
    *) die "Link Shop Bot harus diawali http:// atau https://" ;;
  esac
}
require_shop() {
  while :; do
    if [ "$SHOP_URL_SET" = "1" ] && [ -n "${SHOP_URL//[[:space:]]/}" ]; then
      validate_shop "$SHOP_URL"
      return 0
    fi
    if [ "$ASSUME_YES" = "1" ] || ! (exec </dev/tty) 2>/dev/null; then
      die "Link Shop Bot wajib diisi. Pakai --shop-url \"https://...\" (tidak ada default)."
    fi
    printf 'Link Shop Bot (wajib, tanpa default): '
    IFS= read -r SHOP_URL < /dev/tty || die "Link Shop Bot wajib diisi."
    if [ -z "${SHOP_URL//[[:space:]]/}" ]; then
      warn "Link Shop Bot tidak boleh kosong."
      continue
    fi
    case "$SHOP_URL" in
      http://*|https://*) SHOP_URL_SET=1 ;;
      *) warn "Link harus diawali http:// atau https://"; SHOP_URL_SET=0 ;;
    esac
  done
}
list_admins() {
  php "$PANEL/artisan" tinker --execute='foreach (Pterodactyl\Models\User::where("root_admin", 1)->orderBy("id")->get(["id", "username"]) as $u) { echo $u->id . "\t" . $u->username . "\n"; }' 2>/dev/null | grep -E '^[0-9]+' || true
}
admin_ok() {
  PT_MAIN_ID="$1" php "$PANEL/artisan" tinker --execute='$u = Pterodactyl\Models\User::find((int) getenv("PT_MAIN_ID")); echo ($u && $u->root_admin) ? "1" : "0";' 2>/dev/null | tail -n1
}
require_main_admin() {
  while :; do
    if [ -n "$MAIN_ADMIN_ID" ]; then
      case "$MAIN_ADMIN_ID" in
        ''|*[!0-9]*) die "--main-admin-id harus angka (ID user)." ;;
      esac
      [ "$MAIN_ADMIN_ID" -gt 0 ] || die "--main-admin-id harus lebih besar dari 0."
      [ "$(admin_ok "$MAIN_ADMIN_ID")" = "1" ] || die "User ID $MAIN_ADMIN_ID bukan root_admin / tidak ditemukan."
      return 0
    fi
    if [ "$ASSUME_YES" = "1" ] || ! (exec </dev/tty) 2>/dev/null; then
      die "ID Admin Utama wajib diisi. Pakai --main-admin-id N (tidak ada default)."
    fi
    printf '\nAdmin terdeteksi (root_admin):\n'
    list_admins | while IFS= read -r line; do
      printf '  ID %s\n' "$line"
    done
    printf '\nID Admin Utama: '
    IFS= read -r MAIN_ADMIN_ID < /dev/tty || die "ID Admin Utama wajib diisi."
    case "$MAIN_ADMIN_ID" in
      ''|*[!0-9]*) warn "ID harus angka."; MAIN_ADMIN_ID=""; continue ;;
    esac
    [ "$MAIN_ADMIN_ID" -gt 0 ] || { warn "ID harus lebih besar dari 0."; MAIN_ADMIN_ID=""; continue; }
    if [ "$(admin_ok "$MAIN_ADMIN_ID")" != "1" ]; then
      warn "ID $MAIN_ADMIN_ID bukan root_admin / tidak ditemukan."
      MAIN_ADMIN_ID=""
      continue
    fi
    return 0
  done
}

usage() {
  cat <<'EOF'
quick-install.sh — installer instan pterodactyl-theme
  Tanpa flag = tema + roles + gembok + maintenance + Chat Room + Foto Profil,
  lalu tanya ID admin + link shop.

  --panel DIR        lokasi panel (default /var/www/pterodactyl)
  --ref REF          tag yang dipakai (default v1.1.15)
  --shop-url URL     link Shop Bot (wajib, tidak ada default)
  --all              tema + roles + gembok + maintenance + Chat Room + Foto Profil
  --theme-only       pasang tema saja, tanpa roles/chat/gembok/profil
  --edge             pakai branch main (tanpa jaminan stabil)
  --sha256 HASH      cek sha256 tarball manual
  --no-verify        lewati verifikasi SHA256SUMS
  --dry-run          cuma tampilkan rencana, tidak mengubah apa pun
  --yes              non-interaktif (wajib --main-admin-id + --shop-url)
  --skip-music --skip-leaderboard --skip-widgets
  --skip-maintenance lewati Maintenance Mode (ikut --all secara default)
  --no-chat          lewati Chat Room (ikut --all/default)
  --profile          pasang Foto Profil (default)
  --no-profile       lewati Foto Profil
  --roles            pasang Panel Roles + isolasi (wajib --main-admin-id)
  --main-admin-id N  ID user Developer Panel / Admin Utama
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --panel) shift; [ $# -gt 0 ] || die "--panel butuh nilai"; PANEL="$1" ;;
    --ref) shift; [ $# -gt 0 ] || die "--ref butuh nilai"; REF="$1" ;;
    --shop-url) shift; [ $# -gt 0 ] || die "--shop-url butuh nilai"; SHOP_URL="$1"; SHOP_URL_SET=1 ;;
    --all) DO_ALL=1; DO_ROLES=1; DO_CHAT=1; MODE_SET=1 ;;
    --theme-only|--no-roles) THEME_ONLY=1; DO_ROLES=0; DO_CHAT=0; DO_PROFILE=0; MODE_SET=1 ;;
    --edge) REF="main" ;;
    --sha256) shift; [ $# -gt 0 ] || die "--sha256 butuh nilai"; SHA256_EXPECT="$1" ;;
    --no-verify) NO_VERIFY=1 ;;
    --dry-run) DRY_RUN=1 ;;
    --yes|-y) ASSUME_YES=1 ;;
    --skip-music) SKIP_MUSIC=1 ;;
    --skip-leaderboard) SKIP_LEADERBOARD=1 ;;
    --skip-widgets) SKIP_WIDGETS=1 ;;
    --skip-maintenance|--no-maintenance) SKIP_MAINTENANCE=1 ;;
    --chat) DO_CHAT=1 ;;
    --no-chat|--skip-chat) NO_CHAT=1 ;;
    --profile) DO_PROFILE=1 ;;
    --no-profile|--skip-profile) DO_PROFILE=0 ;;
    --roles) DO_ROLES=1; MODE_SET=1 ;;
    --main-admin-id) shift; [ $# -gt 0 ] || die "--main-admin-id butuh nilai"; MAIN_ADMIN_ID="$1" ;;
    --main-admin-id=*) MAIN_ADMIN_ID="${1#*=}" ;;
    --help|-h) usage; exit 0 ;;
    *) die "flag tidak dikenal: $1 (pakai --help)" ;;
  esac
  shift
done
# Tanpa flag + interaktif = all-in-one (tema + roles + gembok + maintenance + chat).
# Mode --yes tanpa flag tetap tema saja supaya otomasi lama tidak pecah.
if [ "$MODE_SET" = "0" ] && [ "$ASSUME_YES" = "0" ]; then
  DO_ALL=1; DO_ROLES=1; DO_CHAT=1
fi
# --no-chat / --theme-only selalu menang di urutan terakhir.
if [ "$NO_CHAT" = "1" ] || [ "$THEME_ONLY" = "1" ]; then
  DO_CHAT=0
fi

# ---------- deteksi panel ----------
if [ ! -f "$PANEL/artisan" ]; then
  CANDIDATES="$(find /var/www -maxdepth 2 -name artisan -type f 2>/dev/null | sed 's:/artisan$::' || true)"
  COUNT="$(printf '%s\n' "$CANDIDATES" | grep -c . || true)"
  if [ "$COUNT" = "1" ]; then
    PANEL="$CANDIDATES"
    warn "panel tidak di $DEFAULT_PANEL, pakai: $PANEL"
  else
    die "panel tidak ditemukan. Tentukan manual: --panel /path/ke/panel"
  fi
fi
[ -f "$PANEL/artisan" ] || die "$PANEL bukan folder panel Pterodactyl"
PANEL="$(cd "$PANEL" && pwd)"

# ---------- link Shop Bot: wajib diisi, tidak ada default ----------
CFG_REL="public/assets/custom-theme-config.js"
CFG_FILE="$PANEL/$CFG_REL"
# ---------- syarat dasar ----------
for bin in curl tar sha256sum php python3 crontab; do
  command -v "$bin" >/dev/null 2>&1 || die "'$bin' tidak terpasang"
done
if [ "$DRY_RUN" = "0" ] && [ "$(id -u)" != "0" ]; then
  die "install butuh root. Pakai: sudo bash $0 --yes"
fi

VER="$(sed -n "s/.*'version'[[:space:]]*=>[[:space:]]*'\([0-9][0-9.]*\)'.*/\1/p" "$PANEL/config/app.php" 2>/dev/null | head -n1 || true)"
if [ -n "$VER" ]; then
  SMALLEST="$(printf '%s\n%s\n' "$VER" "$MIN_PANEL" | sort -V | sed -n '1p')"
  [ "$SMALLEST" = "$MIN_PANEL" ] || die "Panel $VER terlalu lama. Minimal $MIN_PANEL"
else
  warn "versi panel tidak terdeteksi, lanjut (minimal $MIN_PANEL)"
fi
PHPV="$(php -r 'echo PHP_VERSION;' 2>/dev/null || true)"
if [ -n "$PHPV" ]; then
  SMALLEST="$(printf '%s\n%s\n' "$PHPV" "$MIN_PHP" | sort -V | sed -n '1p')"
  [ "$SMALLEST" = "$MIN_PHP" ] || die "PHP $PHPV terlalu lama. Minimal $MIN_PHP"
fi
FREE_KB="$(df -Pk /tmp | awk 'NR==2 {print $4}')"
[ "${FREE_KB:-0}" -ge 300000 ] || die "Ruang /tmp kurang dari 300 MB"
# ---------- mode + input wajib ----------
MODE_DESC="Tema"
[ "$DO_ROLES" = "1" ] && MODE_DESC="Tema + Roles + Gembok"
[ "$DO_ROLES" = "1" ] && [ "$SKIP_MAINTENANCE" = "0" ] && MODE_DESC="$MODE_DESC + Maintenance"
[ "$DO_CHAT" = "1" ] && MODE_DESC="$MODE_DESC + Chat Room"
log ""
log "=== Pterodactyl Theme Installer ==="
log "  Panel : $PANEL (v${VER:-?})"
log "  Mode  : $MODE_DESC"
log ""
if [ "$DRY_RUN" = "0" ]; then
  if [ "$DO_ROLES" = "1" ]; then
    require_main_admin
  fi
  require_shop
fi
# ---------- kerja di temp ----------
TMP="$(mktemp -d /tmp/pti.XXXXXX)"
BK="$TMP/backup"
cleanup() { rm -rf "$TMP"; }
trap cleanup EXIT

TARBALL="$TMP/theme.tar.gz"
TOP=""
SRC=""

log "[*] Panel  : $PANEL (v${VER:-?})"
log "[*] Theme  : $REPO @ $REF"
log "[*] Mode   : $([ "$DRY_RUN" = "1" ] && echo 'DRY-RUN (tidak mengubah file)' || echo 'INSTALL')"

if [ "$REF" = "main" ]; then
  URL="https://codeload.github.com/$REPO/tar.gz/refs/heads/main"
else
  URL="https://codeload.github.com/$REPO/tar.gz/refs/tags/$REF"
fi
log "[1/5] Download $REF ..."
for i in 1 2 3; do
  if curl -fsSL --retry 2 -o "$TARBALL" "$URL"; then break; fi
  [ "$i" = "3" ] && die "download gagal: $URL"
  warn "download gagal, coba lagi ($i/3)"
  sleep 2
done

if [ -n "$SHA256_EXPECT" ]; then
  ACTUAL="$(sha256sum "$TARBALL" | awk '{print $1}')"
  [ "$ACTUAL" = "$SHA256_EXPECT" ] || die "sha256 tarball tidak cocok. Dapat: $ACTUAL"
  log "      sha256 tarball cocok"
fi

log "[2/5] Extract ..."
tar -xzf "$TARBALL" -C "$TMP"
TOP="$(find "$TMP" -maxdepth 1 -mindepth 1 -type d ! -path "$BK" | sort | sed -n '1p')"
[ -n "$TOP" ] && [ -f "$TOP/install.sh" ] || die "isi tarball tidak valid"
SRC="$TOP"

if [ "$NO_VERIFY" = "0" ] && [ "$SHA256_EXPECT" = "" ]; then
  SUMS="$TMP/SHA256SUMS"
  SUMS_URL="https://raw.githubusercontent.com/$REPO/$REF/SHA256SUMS"
  if curl -fsSL -o "$SUMS" "$SUMS_URL" 2>/dev/null; then
    log "[3/5] Verifikasi SHA256SUMS ..."
    ( cd "$SRC" && sha256sum -c --quiet "$SUMS" ) || die "verifikasi file gagal (SHA256SUMS tidak cocok)"
    log "      semua file cocok"
  elif [ -f "$SRC/SHA256SUMS" ]; then
    warn "SHA256SUMS remote tidak bisa diambil, pakai dari tarball"
    ( cd "$SRC" && sha256sum -c --quiet SHA256SUMS ) || die "verifikasi file gagal"
    log "      semua file cocok"
  else
    warn "SHA256SUMS tidak ada — verifikasi dilewati"
  fi
else
  log "[3/5] Verifikasi dilewati"
fi

# ---------- rencana + file yang dilindungi ----------
ASSETS="$(cd "$SRC" && ls assets 2>/dev/null || true)"
TOUCHED=""
log "[4/5] Rencana perubahan:"
for f in $ASSETS; do
  rel="public/assets/$f"
  if [ ! -e "$PANEL/$rel" ]; then
    log "  + BARU    $rel"
  elif cmp -s "$SRC/assets/$f" "$PANEL/$rel"; then
    log "  = sama    $rel"
  else
    log "  ~ UBAH    $rel"
  fi
  TOUCHED="$TOUCHED $rel"
done
for pair in "templates/base-core.blade.php:resources/views/templates/base/core.blade.php" \
            "templates/auth-core.blade.php:resources/views/templates/auth/core.blade.php"; do
  src="${pair%%:*}"; rel="${pair##*:}"
  if [ ! -e "$PANEL/$rel" ]; then log "  + BARU    $rel"
  elif cmp -s "$SRC/$src" "$PANEL/$rel"; then log "  = sama    $rel"
  else log "  ~ UBAH    $rel"; fi
  TOUCHED="$TOUCHED $rel"
done
TOUCHED="$TOUCHED $CFG_REL"
[ -e "$PANEL/resources/views/layouts/admin.blade.php" ] && TOUCHED="$TOUCHED resources/views/layouts/admin.blade.php"
for rel in routes/base.php routes/chat.php routes/music.php routes/leaderboard.php routes/widgets.php \
           app/Http/Kernel.php \
           app/Http/Controllers/ChatController.php app/Http/Controllers/LeaderboardController.php \
           app/Http/Controllers/WidgetController.php app/Http/Controllers/ProfileAvatarController.php \
           app/Http/Controllers/Admin/WidgetController.php \
           app/Http/Controllers/Music/MusicUploadController.php \
           app/Http/Middleware/TrackVisitor.php \
           app/Console/Commands/CollectLeaderboardCommand.php app/Console/Commands/ChatPruneCommand.php; do
  [ -e "$PANEL/$rel" ] && TOUCHED="$TOUCHED $rel"
done

log "  backend: musik=$([ "$SKIP_MUSIC" = "1" ] && echo skip || echo pasang)" \
    "leaderboard=$([ "$SKIP_LEADERBOARD" = "1" ] && echo skip || echo pasang)" \
    "widget=$([ "$SKIP_WIDGETS" = "1" ] && echo skip || echo pasang)" \
    "chat=$([ "$DO_CHAT" = "1" ] && echo pasang || echo skip)" \
    "profile=$([ "$DO_PROFILE" = "1" ] && echo pasang || echo skip)"
log "  shop bot: ${SHOP_URL:-wajib diisi saat install}"
log "  roles+gembok: $([ "$DO_ROLES" = "1" ] && echo pasang || echo skip)"
log "  maintenance : $([ "$DO_ROLES" = "1" ] && [ "$SKIP_MAINTENANCE" = "0" ] && echo 'pasang (nonaktif)' || echo skip)"

if [ "$DRY_RUN" = "1" ]; then
  log "[5/5] DRY-RUN selesai. Tidak ada file yang diubah."
  exit 0
fi

if [ "$ASSUME_YES" != "1" ]; then
  if (exec </dev/tty) 2>/dev/null; then
    printf 'Lanjut install? Link Shop: %s [y/N] ' "$SHOP_URL"
    read -r answer < /dev/tty || answer=""
    case "$answer" in y|Y|yes|YES) ;; *) die "dibatalkan" ;; esac
  else
    die "bukan TTY. Jalankan ulang dengan --yes kalau sudah yakin"
  fi
fi

# ---------- snapshot + install ----------
snapshot() {
  mkdir -p "$BK"
  for rel in $TOUCHED; do
    if [ -e "$PANEL/$rel" ]; then
      mkdir -p "$BK/$(dirname "$rel")"
      cp -a "$PANEL/$rel" "$BK/$rel"
    fi
  done
  printf '%s\n' $TOUCHED > "$TMP/existing.txt"
}
restore() {
  [ -d "$BK" ] || return 0
  warn "install gagal — mengembalikan file yang tersentuh"
  while IFS= read -r rel; do
    [ -z "$rel" ] && continue
    if [ -e "$BK/$rel" ]; then
      cp -a "$BK/$rel" "$PANEL/$rel"
    else
      rm -f "$PANEL/$rel"
    fi
  done < "$TMP/existing.txt"
  php "$PANEL/artisan" view:clear >/dev/null 2>&1 || true
}

log "[5/5] Install ..."
snapshot

write_shop_config() {
  mkdir -p "$(dirname "$CFG_FILE")"
  python3 - "$CFG_FILE" "$SHOP_URL" <<'PY'
import json, sys
path, url = sys.argv[1], sys.argv[2]
with open(path, 'w', encoding='utf-8') as f:
    f.write('window.PTERO_CFG = ' + json.dumps({'shopUrl': url}, ensure_ascii=False) + ';\n')
PY
  WEBUSER="www-data"; id -u nginx >/dev/null 2>&1 && WEBUSER="nginx"
  chown "$WEBUSER:$WEBUSER" "$CFG_FILE" 2>/dev/null || true
}

on_error() {
  rc=$?
  restore
  die "install dibatalkan (exit $rc)"
}
trap on_error ERR

export PANEL_DIR="$PANEL"
export SHOP_URL
export SKIP_MUSIC SKIP_LEADERBOARD SKIP_WIDGETS
( cd "$SRC" && bash ./install.sh )
if [ "$DO_CHAT" = "1" ]; then
  ( cd "$SRC" && bash ./chat-install.sh )
fi
if [ "$DO_PROFILE" = "1" ]; then
  ( cd "$SRC" && bash ./profile-install.sh )
fi
if [ "$DO_ROLES" = "1" ]; then
  log "[*] Pasang Panel Roles (Developer Panel ID: $MAIN_ADMIN_ID)..."
  ( cd "$SRC" && bash ./roles-install.sh --yes --main-admin-id "$MAIN_ADMIN_ID" )
fi
if [ "$DO_ROLES" = "1" ] && [ "$SKIP_MAINTENANCE" = "0" ]; then
  log "[*] Pasang Maintenance Mode (default nonaktif)..."
  ( cd "$SRC" && bash ./maintenance-install.sh --main-admin-id "$MAIN_ADMIN_ID" )
fi
write_shop_config

php "$PANEL/artisan" view:clear >/dev/null 2>&1 || true
trap - ERR

# health check singkat: leaderboard 0 online = cron/Wings belum sehat
if [ "$SKIP_LEADERBOARD" = "0" ]; then
  LB_FILE="$PANEL/storage/app/leaderboard.json"
  LB_ONLINE="$(python3 - "$LB_FILE" <<'PY'
import json, sys
try:
    print(int(json.load(open(sys.argv[1])).get('total_online', 0)))
except Exception:
    print(0)
PY
)"
  if [ "$LB_ONLINE" = "0" ]; then
    WEBUSER="www-data"; id -u nginx >/dev/null 2>&1 && WEBUSER="nginx"
    warn "Leaderboard masih 0 server online."
    warn "  Cek: sudo -u $WEBUSER php $PANEL/artisan leaderboard:collect -v"
    warn "      systemctl status wings --no-pager"
    warn "  Status server kuning + 0 online biasanya node/Wings belum konek ke panel."
  fi
fi

# chat: tombol selalu tampil; pastikan backend sesuai mode
if [ "$DO_CHAT" = "1" ] && ! grep -q "chat.php" "$PANEL/routes/base.php" 2>/dev/null; then
  warn "Chat Room dipilih tapi backend BELUM terpasang."
  warn "  Cek log install di atas, atau jalankan: sudo ./chat-install.sh"
fi
if [ "$DO_CHAT" = "0" ]; then
  log "    Chat Room: dilewati (pakai --all / tanpa --no-chat untuk pasang)"
fi

log ""
log "[✓] Selesai. Ref: $REF"
log "    Shop Bot: $SHOP_URL"
if [ "$DO_ROLES" = "1" ]; then
  log "    Panel Roles + gembok: aktif (Developer Panel ID $MAIN_ADMIN_ID)"
  if [ "$SKIP_MAINTENANCE" = "0" ]; then
    log "    Maintenance Mode: terpasang, status NONAKTIF"
  fi
else
  log "    Panel Roles: tidak dipasang (pakai --all --main-admin-id N)"
fi
log "    Asset baru: $(ls "$PANEL/public/assets" | grep -c '^custom-' ) file custom-*"
log "    Hard refresh browser (Ctrl+Shift+R) atau Incognito."
log "    Kalau pakai Cloudflare: Purge Cache sekali."
