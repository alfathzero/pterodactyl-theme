#!/usr/bin/env bash
# ============================================================
#  quick-uninstall.sh — hapus pterodactyl-theme (tag tetap + verifikasi)
#
#  Pakai:
#    curl -fsSL https://raw.githubusercontent.com/alfathzero/\
#pterodactyl-theme/v1.1.15/quick-uninstall.sh -o /tmp/ptu.sh
#    bash /tmp/ptu.sh --dry-run
#    sudo bash /tmp/ptu.sh --yes
#
#  Flag:
#    --panel DIR       lokasi panel (default /var/www/pterodactyl)
#    --ref REF         tag yang dipakai (default v1.1.15)
#    --edge            pakai branch main
#    --chat            sekalian cabut Chat Room (tabel chat_* ditanya lagi)
#    --purge-chat      cabut Chat Room + DROP tabel chat_* (pesan hilang)
#    --profile         cabut Foto Profil (default; simpan: --keep-profile)
#    --purge-profile   cabut Foto Profil + hapus avatar + drop kolom/migration
#    --purge-music     hapus permanen folder storage/app/music
#    --dry-run         cuma tampilkan rencana
#    --yes             non-interaktif
#    --help
# ============================================================
set -euo pipefail

REPO="alfathzero/pterodactyl-theme"
DEFAULT_REF="v1.1.15"
DEFAULT_PANEL="/var/www/pterodactyl"

REF="$DEFAULT_REF"
PANEL="${PANEL_DIR:-$DEFAULT_PANEL}"
DRY_RUN=0
ASSUME_YES=0
DO_CHAT=0
NO_CHAT=0
PURGE_CHAT=0
DO_PROFILE=1     # default ikut cabut; --keep-profile untuk menyimpan
PURGE_PROFILE=0
PURGE_MUSIC=0
DO_ROLES=0
PURGE_ROLES=0
THEME_ONLY=0
MODE_SET=0

log()  { printf '%s\n' "$*"; }
warn() { printf '[!] %s\n' "$*" >&2; }
die()  { printf '[x] %s\n' "$*" >&2; exit 1; }

usage() {
  cat <<'EOF'
quick-uninstall.sh — hapus pterodactyl-theme
  Tanpa flag = cabut tema + roles + gembok + maintenance + Chat Room + Foto Profil
  (tabel chat_*, data role, & file avatar disimpan).

  --panel DIR       lokasi panel (default /var/www/pterodactyl)
  --ref REF         tag yang dipakai (default v1.1.15)
  --theme-only      cabut tema + profil saja, roles+chat tetap terpasang
  --edge            pakai branch main
  --no-chat         jangan cabut Chat Room
  --chat            cabut Chat Room (tabel chat_* disimpan)
  --purge-chat      cabut Chat Room + drop tabel chat_*
  --profile         cabut Foto Profil (default)
  --no-profile      jangan cabut Foto Profil (sama dengan --keep-profile)
  --purge-profile   cabut Foto Profil + hapus avatar + drop kolom/migration
  --roles           cabut Panel Roles + isolasi (data disimpan)
  --purge-roles     cabut roles + DROP tabel/kolom buatan installer
  --all             cabut tema + roles + gembok + maintenance + Chat Room + Foto Profil (data disimpan)
  --purge-all       seperti --all + DROP tabel/kolom roles + tabel chat_* + data profil
  --purge-music     hapus folder storage/app/music
  --dry-run         cuma tampilkan rencana
  --yes             non-interaktif
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --panel) shift; [ $# -gt 0 ] || die "--panel butuh nilai"; PANEL="$1" ;;
    --ref) shift; [ $# -gt 0 ] || die "--ref butuh nilai"; REF="$1" ;;
    --edge) REF="main" ;;
    --chat) DO_CHAT=1 ;;
    --purge-chat) DO_CHAT=1; PURGE_CHAT=1 ;;
    --no-chat|--skip-chat) NO_CHAT=1 ;;
    --profile) DO_PROFILE=1 ;;
    --no-profile|--skip-profile|--keep-profile) DO_PROFILE=0 ;;
    --purge-profile) DO_PROFILE=1; PURGE_PROFILE=1 ;;
    --roles) DO_ROLES=1; MODE_SET=1 ;;
    --purge-roles) DO_ROLES=1; PURGE_ROLES=1; MODE_SET=1 ;;
    --all) DO_ROLES=1; DO_CHAT=1; MODE_SET=1 ;;
    --purge-all) DO_ROLES=1; PURGE_ROLES=1; DO_CHAT=1; PURGE_CHAT=1; DO_PROFILE=1; PURGE_PROFILE=1; MODE_SET=1 ;;
    --theme-only|--no-roles) THEME_ONLY=1; DO_ROLES=0; DO_CHAT=0; DO_PROFILE=1; MODE_SET=1 ;;
    --purge-music) PURGE_MUSIC=1 ;;
    --dry-run) DRY_RUN=1 ;;
    --yes|-y) ASSUME_YES=1 ;;
    --help|-h) usage; exit 0 ;;
    *) die "flag tidak dikenal: $1 (pakai --help)" ;;
  esac
  shift
done
# Tanpa flag = cabut tema + roles + gembok + maintenance + chat (aman: tetap ada konfirmasi).
if [ "$MODE_SET" = "0" ]; then
  DO_ROLES=1
  DO_CHAT=1
fi
# --no-chat / --theme-only selalu menang.
if [ "$NO_CHAT" = "1" ] || [ "$THEME_ONLY" = "1" ]; then
  DO_CHAT=0
  PURGE_CHAT=0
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

# ---------- syarat dasar ----------
for bin in curl tar sha256sum php python3; do
  command -v "$bin" >/dev/null 2>&1 || die "'$bin' tidak terpasang"
done
if [ "$DRY_RUN" = "0" ] && [ "$(id -u)" != "0" ]; then
  die "uninstall butuh root. Pakai: sudo bash $0 --yes"
fi

# ---------- kerja di temp ----------
TMP="$(mktemp -d /tmp/ptu.XXXXXX)"
cleanup() { rm -rf "$TMP"; }
trap cleanup EXIT

TARBALL="$TMP/theme.tar.gz"
log "[*] Panel : $PANEL"
log "[*] Theme : $REPO @ $REF"
log "[*] Mode  : $([ "$DRY_RUN" = "1" ] && echo 'DRY-RUN (tidak mengubah file)' || echo 'UNINSTALL')"

if [ "$REF" = "main" ]; then
  URL="https://codeload.github.com/$REPO/tar.gz/refs/heads/main"
else
  URL="https://codeload.github.com/$REPO/tar.gz/refs/tags/$REF"
fi
log "[1/4] Download $REF ..."
for i in 1 2 3; do
  if curl -fsSL --retry 2 -o "$TARBALL" "$URL"; then break; fi
  [ "$i" = "3" ] && die "download gagal: $URL"
  warn "download gagal, coba lagi ($i/3)"
  sleep 2
done

log "[2/4] Extract ..."
tar -xzf "$TARBALL" -C "$TMP"
SRC="$(find "$TMP" -maxdepth 1 -mindepth 1 -type d | sort | sed -n '1p')"
[ -n "$SRC" ] && [ -f "$SRC/uninstall.sh" ] || die "isi tarball tidak valid"

log "[3/4] Verifikasi SHA256SUMS ..."
if [ -f "$SRC/SHA256SUMS" ]; then
  ( cd "$SRC" && sha256sum -c --quiet SHA256SUMS ) || die "verifikasi file gagal (SHA256SUMS tidak cocok)"
  log "      semua file cocok"
else
  warn "SHA256SUMS tidak ada — verifikasi dilewati"
fi

log "[4/4] Rencana hapus:"
log "  - tema (template balik default, asset custom-* dibuang)"
log "  - backend musik, leaderboard, widget, orb admin"
log "  - Chat Room    : $([ "$DO_CHAT" = "1" ] && echo "cabut (drop tabel: $([ "$PURGE_CHAT" = "1" ] && echo ya || echo tidak))" || echo 'dibiarkan')"
log "  - Foto Profil  : $([ "$DO_PROFILE" = "1" ] && echo -n 'cabut' || echo -n 'dibiarkan')$([ "$DO_PROFILE" = "1" ] && { [ "$PURGE_PROFILE" = "1" ] && echo ' + HAPUS avatar/kolom' || echo ' (data disimpan)'; })"
log "  - File musik   : $([ "$PURGE_MUSIC" = "1" ] && echo 'HAPUS permanen' || echo 'disimpan')"
log "  - Panel Roles  : $([ "$DO_ROLES" = "1" ] && echo 'cabut' || echo 'dibiarkan')$([ "$PURGE_ROLES" = "1" ] && echo ' + DROP data' || echo '')"
log "  - Maintenance  : $([ "$DO_ROLES" = "1" ] && echo 'cabut' || echo 'dibiarkan')$([ "$PURGE_ROLES" = "1" ] && echo ' + HAPUS state' || echo '')"

if [ "$DRY_RUN" = "1" ]; then
  log "DRY-RUN selesai. Tidak ada file yang diubah."
  exit 0
fi

if [ "$ASSUME_YES" != "1" ]; then
  if (exec </dev/tty) 2>/dev/null; then
    printf 'Lanjut hapus %s? [y/N] ' "$([ "$DO_ROLES" = "1" ] && echo 'tema + roles + gembok + maintenance' || echo 'tema')$([ "$DO_CHAT" = "1" ] && echo ' + chat')$([ "$DO_PROFILE" = "1" ] && echo ' + profil')"
    read -r answer < /dev/tty || answer=""
    case "$answer" in y|Y|yes|YES) ;; *) die "dibatalkan" ;; esac
  else
    die "bukan TTY. Jalankan ulang dengan --yes kalau sudah yakin"
  fi
fi

export PANEL_DIR="$PANEL"
cd "$SRC"

if [ "$DO_ROLES" = "1" ] && [ -f ./maintenance-uninstall.sh ]; then
  log "[*] Cabut Maintenance Mode..."
  if [ "$PURGE_ROLES" = "1" ]; then
    bash ./maintenance-uninstall.sh --purge
  else
    bash ./maintenance-uninstall.sh
  fi
fi

if [ "$DO_ROLES" = "1" ] && [ -f ./roles-uninstall.sh ]; then
  log "[*] Cabut Panel Roles..."
  if [ "$PURGE_ROLES" = "1" ]; then
    bash ./roles-uninstall.sh --yes --purge-roles
  else
    bash ./roles-uninstall.sh --yes
  fi
fi
if [ "$DO_CHAT" = "1" ] && [ -f ./chat-uninstall.sh ]; then
  log "[*] Cabut Chat Room..."
  if [ "$PURGE_CHAT" = "1" ]; then
    printf 'y\n' | bash ./chat-uninstall.sh
  else
    printf 'n\n' | bash ./chat-uninstall.sh
  fi
fi
log "[*] Cabut tema utama..."
bash ./uninstall.sh

# --keep-profile: uninstall.sh ikut menghapus asset/tag profil, jadi pasang ulang
# supaya backend yang sengaja disimpan tetap bisa dipakai.
if [ "$DO_PROFILE" = "0" ] && [ -f "$PANEL/routes/profile.php" ] && [ -f ./profile-install.sh ]; then
  log "[*] Foto Profil dipertahankan — pasang ulang asset/tag..."
  bash ./profile-install.sh >/dev/null 2>&1 || warn "gagal pasang ulang asset profil"
fi

if [ "$DO_PROFILE" = "1" ] && [ -f ./profile-uninstall.sh ]; then
  log "[*] Cabut Foto Profil..."
  if [ "$PURGE_PROFILE" = "1" ]; then
    bash ./profile-uninstall.sh --purge
  else
    bash ./profile-uninstall.sh
  fi
fi

if [ "$PURGE_MUSIC" = "1" ]; then
  log "[*] Hapus permanen file musik..."
  rm -rf "$PANEL/storage/app/music"
fi

php "$PANEL/artisan" view:clear >/dev/null 2>&1 || true
php "$PANEL/artisan" route:clear >/dev/null 2>&1 || true || true

log ""
log "[✓] Selesai. Panel balik ke tampilan default."
log "    Hard refresh browser (Ctrl+Shift+R) atau Incognito."
