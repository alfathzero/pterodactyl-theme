#!/usr/bin/env bash
# ============================================================
#  maintenance.sh — kontrol cepat Maintenance Mode
#
#  Pakai:
#     sudo ./maintenance.sh status
#     sudo ./maintenance.sh on
#     sudo ./maintenance.sh off
#     sudo ./maintenance.sh on --title "Upgrade" --message "..." \
#          --progress 60 --eta "30 menit" --ids 6 --ips "10.0.0.*"
#
#  Info lengkap juga bisa diubah lewat /maintenance/admin.
# ============================================================
set -euo pipefail

PANEL_DIR="${PANEL_DIR:-/var/www/pterodactyl}"
JSON="$PANEL_DIR/storage/app/maintenance.json"

MAIN_ID="${PANEL_MAIN_ADMIN_ID:-}"
if [ -z "$MAIN_ID" ]; then
  MAIN_ID="$(grep -oP '^PANEL_MAIN_ADMIN_ID=\K[0-9]+' "$PANEL_DIR/.env" 2>/dev/null | head -1 || true)"
fi
if [ -z "$MAIN_ID" ]; then
  MAIN_ID="$(grep -oP "'panel_main_admin_id'\s*=>\s*(?:\(int\)\s*)?\K[0-9]+" "$PANEL_DIR/config/pterodactyl.php" 2>/dev/null | head -1 || true)"
fi
if [ -z "$MAIN_ID" ]; then
  MAIN_ID="$(grep -oP "'main_admin_id'\s*=>\s*(?:\(int\)\s*)?\K[0-9]+" "$PANEL_DIR/config/pterodactyl.php" 2>/dev/null | head -1 || true)"
fi
export PANEL_DEFAULT_ADMIN_ID="$MAIN_ID"

die() { printf '[x] %s\n' "$*" >&2; exit 1; }

[ -f "$PANEL_DIR/artisan" ] || die "Panel tidak ditemukan di $PANEL_DIR."
[ -f "$JSON" ] || die "Maintenance belum terpasang (jalankan maintenance-install.sh)."

WEBUSER="www-data"
id -u nginx >/dev/null 2>&1 && WEBUSER="nginx"

CMD="${1:-status}"
case "$CMD" in
  on|off|status) shift || true ;;
  -h|--help)
    cat <<'EOF'
maintenance.sh on|off|status [opsi]
  --title "..."      judul halaman
  --message "..."    pesan
  --badge "..."      badge
  --brand "..."      brand
  --progress N       0-100, kosongkan dengan --progress "" untuk indeterminate
  --eta "..."        estimasi
  --ids 6,7          ID admin bypass
  --ips "10.0.0.*"   IP whitelist
EOF
    exit 0
    ;;
  *)
    die "Perintah tidak dikenal: $CMD (pakai on|off|status)"
    ;;
esac

php -r '
$path = $argv[1];
$cmd  = $argv[2];
$args = array_slice($argv, 3);

$defaults = [
    "enabled" => false,
    "title" => "Maintenance",
    "message" => "Website sedang dalam pemeliharaan, kembali lagi nanti.",
    "badge" => "PEMELIHARAAN",
    "brand" => "Pterodactyl",
    "progress" => 60,
    "eta" => "",
    "admin_ids" => array_values(array_filter([(int) (getenv("PANEL_DEFAULT_ADMIN_ID") ?: 0)])),
    "allow_ips" => [],
    "updated_at" => null,
];

$data = [];
if (is_file($path)) {
    $raw = file_get_contents($path);
    $decoded = json_decode((string) $raw, true);
    if (is_array($decoded)) {
        $data = $decoded;
    }
}
$data = array_merge($defaults, $data);

$count = count($args);
for ($i = 0; $i < $count; $i++) {
    $key = $args[$i];
    $val = $args[$i + 1] ?? null;

    switch ($key) {
        case "--title":
            if ($val !== null) { $data["title"] = $val; $i++; }
            break;
        case "--message":
            if ($val !== null) { $data["message"] = $val; $i++; }
            break;
        case "--badge":
            if ($val !== null) { $data["badge"] = $val; $i++; }
            break;
        case "--brand":
            if ($val !== null) { $data["brand"] = $val; $i++; }
            break;
        case "--eta":
            if ($val !== null) { $data["eta"] = $val; $i++; }
            break;
        case "--progress":
            if ($val === null || $val === "") {
                $data["progress"] = null;
            } else {
                $data["progress"] = max(0, min(100, (int) $val));
            }
            $i++;
            break;
        case "--ids":
            if ($val !== null) {
                $parts = preg_split("/[\s,;]+/", $val) ?: [];
                $ids = [];
                foreach ($parts as $part) {
                    $part = trim($part);
                    if ($part !== "" && ctype_digit($part)) { $ids[] = (int) $part; }
                }
                $data["admin_ids"] = array_values(array_unique($ids));
                $i++;
            }
            break;
        case "--ips":
            if ($val !== null) {
                $parts = preg_split("/[\r\n,;]+/", $val) ?: [];
                $ips = [];
                foreach ($parts as $part) {
                    $part = trim($part);
                    if ($part !== "") { $ips[] = $part; }
                }
                $data["allow_ips"] = array_values(array_unique($ips));
                $i++;
            }
            break;
    }
}

if (empty($data["admin_ids"])) {
    $fallback = (int) (getenv("PANEL_DEFAULT_ADMIN_ID") ?: 0);
    $data["admin_ids"] = $fallback > 0 ? [$fallback] : [];
}

if ($cmd === "on")  { $data["enabled"] = true; }
if ($cmd === "off") { $data["enabled"] = false; }

if ($cmd !== "status" || count($args) > 0) {
    $data["updated_at"] = date("c");
    $json = json_encode($data, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
    $tmp = $path . ".tmp";
    file_put_contents($tmp, $json . "\n", LOCK_EX);
    @chmod($tmp, 0664);
    rename($tmp, $path);
}

$state = $data["enabled"] ? "AKTIF" : "NONAKTIF";
echo "Status   : " . $state . "\n";
echo "Judul    : " . $data["title"] . "\n";
echo "Pesan    : " . $data["message"] . "\n";
echo "Progress : " . ($data["progress"] === null ? "indeterminate" : $data["progress"] . "%") . "\n";
echo "ETA      : " . ($data["eta"] !== "" ? $data["eta"] : "-") . "\n";
echo "Admin ID : " . implode(", ", $data["admin_ids"]) . "\n";
echo "IP allow : " . (empty($data["allow_ips"]) ? "-" : implode(", ", $data["allow_ips"])) . "\n";
' "$JSON" "$CMD" "$@"

chown "$WEBUSER:$WEBUSER" "$JSON" 2>/dev/null || true
