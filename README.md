# Pterodactyl Theme Pack 🌙

Tema gelap glass + animasi buat **Pterodactyl Panel 1.11+** (Ubuntu 24.04 / PHP 8.3, tidak perlu rebuild React — 100% CSS/JS injeksi lewat blade template).

Dibuat buat **alfa-marketdua-officialss.alfamarket2.my.id** — bebas dipakai ulang.

## Fitur

| Bagian | Fitur |
|---|---|
| 🔐 Halaman Login | Background globe titik 3D muter (canvas, tanpa CDN), ripple + gelombang kejut pas disentuh, globe spin kick, 2 orbit ring + satelit, card 3D tilt ngikutin mouse/jari |
| 🖥 Dashboard | Daftar server jadi glass card, avatar icon gradient ungu, server ON glow hijau napas + bar status pulse, di HP tampil detail IP, CPU%, RAM, Disk per server |
| 📊 Console | Kotak stats (Address/Uptime/CPU/Memory/Disk/Network) jadi glowing glass + **bar progress live** warna ijo→kuning→merah + grafik blok ikut ngaca |
| 🧩 Widget Dashboard | 4 kartu glass di atas daftar server: **🌐 Status Jaringan** (total/online/offline + sparkline 60 menit), **🖥️ Server Saya** (status online + klik ke console, list bisa di-scroll), **📊 Kuota Resource** (RAM/disk terpakai; kalau limit 0 tampil badge "Unlimited" tanpa bar penuh), **👥 Traffic Pengunjung** (pengunjung online 5 menit terakhir, pengunjung hari ini, jumlah kunjungan, pengunjung 7 hari, sparkline 24 jam). Plus **island pengumuman/promo** ala pil iPhone yang bisa diatur dari `/admin` → Widget & Pengumuman: tap buat buka detail, tombol **X** buat hapus pengumuman buat user itu, tampil di **dashboard dan semua halaman server** (console, files, dll), lengkap dengan **notifikasi browser** (user diminta izin; notif muncul sekali per pengumuman, klik notif fokus ke panel + buka island) |
| 🧑 Foto Profil | Setiap user (biasa + admin) bisa **upload foto profil** dari halaman `/account`. Foto di-crop otomatis jadi kotak 256×256, muncul di **chat room** (avatar bulat per pesan) dan **navbar** (ganti ikon akun). Format jpg/png/webp/gif, maks 2 MB. Disimpan privat di `storage/app/private/avatars/`. **Ikut default `quick-install.sh`** (lewati dengan `--no-profile`); butuh `php-gd` |
| 🏆 Leaderboard | Ikon trophy di navbar dashboard → modal **Top 10/20 server** berdasarkan pemakaian **CPU / RAM / Disk** live. Global semua server panel, server offline disembunyikan, auto-refresh 10 detik. Data dikumpulkan background tiap menit lewat `leaderboard:collect` |
| 👥 Panel Roles + Gembok | **Ikut `--all` / default wizard.** 5 level admin (**Admin Panel / Partner Panel / Owner Panel / Business Panel / Developer Panel**) + isolasi user & server: admin non-utama cuma lihat akun/server miliknya + buatannya. **Application API terbuka untuk semua yang sudah punya role**; **Widget & Pengumuman hanya Developer Panel/Admin Utama**; menu Settings/Database/Locations/Nodes/Mounts/Nests tetap main-only. Admin Utama otomatis Developer Panel (level 5) dan kontrol penuh. Butuh `roles-install.sh` |
| 🎧 Orb Menu | Satu orb melayang pojok kanan bawah (tap → mekar 4 bola): **💬 Chat Room**, **🛍️ Shop Bot** (link diisi manual saat install, ikon toko SVG netral), **✈️ Developer Telegram** (link + nama dev), **🎵 Musik**. Orb muncul di semua halaman panel **termasuk `/admin`**. Player musik: play/pause, stop, next/prev, bar progress bisa di-seek. **Playlist per akun** (bukan global): tiap akun cuma lihat lagu yang dia upload sendiri, tetap sinkron lintas device. Upload/hapus dari orb, file privat di `storage/app/music`, kuota 25 lagu / 300 MB per akun |
| 💬 Chat Room | Chat global pake identitas akun. **Semua user login bisa kirim pesan** (maks 2000 karakter, rate limit 40/menit). Admin bisa hapus pesan & mute user (username + avatar + badge ADMIN). Polling 2.5 detik, emoji reaksi (6), **@mention** autocomplete, hapus pesan (diri/admin), **mute user** (10m/1j/24j, admin only), online count, anti-spam & rate-limit, XSS-safe. **Notifikasi browser** (tab background) + suara + badge unread. **Auto-prune: pesan >24 jam kehapus otomatis** (cron, bisa diatur `--hours=`). Ikut default `quick-install.sh` (lewati dengan `--no-chat`); nyentuh app code + DB |
| 📁 Files & halaman lain | Background gradient gelap, nav glass, tombol membulat + hover lift, baris file ngaca halus, animasi masuk berjenjang, highlight table |

Semua animasi otomatis nonaktif kalau OS pakai `prefers-reduced-motion`.

---

## ⚡ Instal instan (tag tetap + verifikasi + dry-run + rollback)

Skrip ini ambil **tag rilis** (`v1.1.15`), bukan `main`, jadi kode yang dieksekusi tidak berubah-ubah. Tiap file dicek pakai `SHA256SUMS`; kalau install gagal di tengah, file panel yang tersentuh dikembalikan dari snapshot.

**Cara paling cepat**
```bash
curl -fsSL https://raw.githubusercontent.com/alfathzero/pterodactyl-theme/v1.1.15/quick-install.sh | sudo bash
```
Installer langsung tanya di terminal:
1. deteksi panel,
2. tampilkan daftar admin `root_admin=1`,
3. **ID Admin Utama wajib diketik** (tanpa default),
4. **Link Shop Bot wajib diisi** (tanpa default),
5. konfirmasi, lalu pasang **tema + roles + gembok + maintenance + Chat Room + Foto Profil**.

**Non-interaktif**
```bash
curl -fsSL https://raw.githubusercontent.com/alfathzero/pterodactyl-theme/v1.1.15/quick-install.sh | sudo bash -s -- --all --main-admin-id 6 --shop-url "https://t.me/toko-kamu" --yes
```
`--all` sudah termasuk tema + roles + gembok + maintenance + Chat Room + Foto Profil.
Tema saja: tambah `--theme-only`. Lewati chat: `--no-chat`. Lewati profil: `--no-profile`.

**Audit / dry-run**
```bash
curl -fsSL https://raw.githubusercontent.com/alfathzero/pterodactyl-theme/v1.1.15/quick-install.sh -o /tmp/pti.sh
bash /tmp/pti.sh --dry-run
sudo bash /tmp/pti.sh
```

**Uninstall**
```bash
curl -fsSL https://raw.githubusercontent.com/alfathzero/pterodactyl-theme/v1.1.15/quick-uninstall.sh | sudo bash
```
Default cabut **tema + roles + gembok + maintenance + Chat Room + Foto Profil** (data role, tabel chat, file avatar, & kolom profil disimpan). `--purge-all` untuk hapus tabel/kolom roles + state maintenance + tabel `chat_*` + data profil, `--theme-only` untuk cabut tema saja (roles/chat/profil dibiarkan), `--no-chat` biarkan chat, `--keep-profile` biarkan profil.

Flag:
```
--panel DIR            lokasi panel (default /var/www/pterodactyl)
--ref REF              tag lain, mis. v1.1.15
--shop-url URL         link Shop Bot (wajib, tidak ada default)
--all                  tema + roles + gembok + maintenance + Chat Room + Foto Profil (wajib --main-admin-id)
--theme-only           pasang tema saja, tanpa roles/chat/gembok/profil
--edge                 pakai main (buat tes, bukan produksi)
--sha256 HASH          cek sha256 tarball manual
--no-verify            lewati verifikasi SHA256SUMS
--dry-run              cuma tampilkan rencana
--yes                  non-interaktif
--skip-music --skip-leaderboard --skip-widgets
--skip-maintenance     lewati Maintenance Mode (ikut --all secara default)
--no-chat              lewati Chat Room (ikut --all/default)
--chat                 pasang Chat Room (manual, biasanya sudah ikut)
--profile              pasang Foto Profil (default)
--no-profile           lewati Foto Profil
--roles                pasang Panel Roles + isolasi user/server (wajib --main-admin-id)
--main-admin-id N      ID user Developer Panel / Admin Utama (wajib kalau --roles)
```

- Panel di folder lain: `--panel /var/www/panel`. Kalau cuma ada satu panel di `/var/www`, skrip deteksi otomatis.
- `main` bergerak tiap commit → `--edge` cuma buat tes. Produksi pakai tag.
- **Panel Pterodactyl harus sudah terpasang & jalan** — skrip ini pasang tema + backend-nya, bukan install panel dari nol.
- Butuh root, `curl`, `tar`, `sha256sum`, `python3`, `crontab`, PHP. Minimal panel 1.11 / PHP 8.0.
- Chat Room (ikut default) bikin tabel DB + cron prune; lewati dengan `--no-chat`. Foto Profil (ikut default) butuh `php-gd`; lewati dengan `--no-profile`.
- Checksum **tarball** (bukan isi repo) tidak disimpan di repo supaya tidak self-reference; kalau mau, masukkan manual `--sha256 <hash>`.

---

## 👥 Panel Roles (ikut default)
```bash
# satu kali, non-interaktif
sudo bash /tmp/pti.sh --yes --roles --main-admin-id 6
```
- `--main-admin-id N` **wajib**. Tidak ada default. Isi ID user yang jadi **Developer Panel / Admin Utama**.
- Installer mengeset user itu `root_admin=1`, role Developer Panel (level 5), dan menyimpan `PANEL_MAIN_ADMIN_ID=N` di `.env`.
- Level panel (tetap 5 level, tidak bisa ditambah):
  | Level | Nama | Hak |
  |---|---|---|
  | 1 | Admin Panel | Kelola user + server milik sendiri dan user buatannya. Bisa buka Application API. Tidak bisa bikin admin atau buka `/admin/roles`. |
  | 2 | Partner Panel | Level 1 + buka `/admin/roles`, assign/remove role Level 1. |
  | 3 | Owner Panel | Level 2 + assign/remove role Level 1–2. |
  | 4 | Business Panel | Level 3 + assign/remove role Level 1–3 (sampai Owner). |
  | 5 | Developer Panel | Kontrol penuh, semua menu terbuka. **Hanya bisa dipegang Admin Utama** dan tidak bisa di-assign ke user lain. |
  | — | Admin Utama | Otomatis Developer Panel. Tidak bisa dihapus/diturunkan/dipindah role. |
- **Isolasi wajib aktif**, tidak ada opsi mematikan. Admin lama (non-utama) otomatis hanya melihat user/server miliknya + buatannya.
- Application API (`/api/application/*` + `/admin/api`) **terbuka untuk semua akun yang sudah punya role L1–L5**. Akun admin yang belum punya role tetap 🔒. Client API (`/api/client/*`) tetap jalan.
- Widget & Pengumuman (`/admin/widgets`) hanya untuk Developer Panel/Admin Utama. Admin Panel/Partner/Owner/Business melihat menu terkunci 🔒.
- Role system Level 1–5 tidak bisa diedit/dihapus. Tidak ada pembuatan role custom.
- **Backup database dulu.** Installer mengubah `users` (kolom role/creator), menambah tabel `panel_roles`, dan menyentuh banyak controller admin.
- Panel dengan mod Sano: installer menetralkan guard main-admin Sano yang dobel dan menyimpan backup `*.bak-roles`. Uninstall mengembalikannya.
- Habis upgrade panel Pterodactyl, jalankan ulang: `sudo ./roles-install.sh --yes --main-admin-id <ID>` (atau quick-install dengan `--roles`).
- Uninstall: `sudo ./roles-uninstall.sh --yes` (file kembali, data role tetap). Hapus total: `--purge-roles`.

## 🔒 Maintenance Mode (ikut `--all`, default NONAKTIF)
```bash
# otomatis terpasang lewat curl polos / --all
# manual (default NONAKTIF, panel tetap jalan)
sudo ./maintenance-install.sh --main-admin-id 6

# nyalakan / matikan / cek status
sudo ./maintenance.sh on --title "Upgrade Panel" --message "Sedang upgrade." --progress 60 --eta "30 menit"
sudo ./maintenance.sh off
sudo ./maintenance.sh status
```
- Saat aktif: **semua** halaman web (`/auth/login`, `/dashboard`, `/admin`, `/account`, console, files) dan **API panel** (`/api/application`, `/api/client`) kena halaman maintenance `503`.
- `/api/remote` (**Wings**) tidak pernah diblok. Server tetap online.
- Login normal terkunci. Halaman maintenance punya tombol **Admin** kecil untuk login admin bypass.
- Admin bypass: ID Admin Utama yang diinput saat install (`PANEL_MAIN_ADMIN_ID`). Bisa diubah di halaman setting.
- Setting lengkap: `https://panel-kamu/maintenance/admin` (judul, pesan, badge, brand, progress, ETA, ID admin, IP whitelist, preview).
- Data disimpan di `storage/app/maintenance.json`. Tidak menyentuh database.
- Backup file panel: `*.bak-maintenance`. Rollback otomatis kalau install gagal.
- Uninstall: `sudo ./maintenance-uninstall.sh` (info tetap). Hapus info: `--purge`.

## 📖 Tutorial pasang di VPS lain (perlahan, step-by-step)

> Syarat: Pterodactyl Panel **sudah terinstall & jalan** di VPS itu, dan lu punya akses **root** via SSH.

### Step 1 — SSH ke VPS tujuan

```bash
ssh root@IP-VPS-TUJUAN
# contoh: ssh root@203.0.113.10
```
Kirim password root / pakai key sesuai setup VPS lu.

### Step 2 — Pastiin git ada

```bash
git --version || apt update && apt install -y git
```

### Step 3 — Clone repo-nya

```bash
git clone https://github.com/alfathzero/pterodactyl-theme.git
cd pterodactyl-theme
```

### Step 4 — Jalankan installer

```bash
sudo chmod +x install.sh
sudo ./install.sh
```

Output sukses kurang lebih:
```
[*] Panel : /var/www/pterodactyl
[1/8] Copy assets (css/js)...
[2/8] Deploy blade templates...
[3/8] Patch orb untuk halaman /admin...
[4/8] Pasang backend orb musik per akun...
[5/8] Pasang leaderboard resource server...
[6/8] Pasang widget dashboard...
[7/8] Clear view cache...
[8/8] Fix permissions...
[✓] Selesai!
```

> Musik otomatis terpasang (controller + route + `storage/app/music`). Leaderboard juga otomatis (collector + cron tiap menit). Widget dashboard juga otomatis (4 kartu + halaman pengumuman di `/admin`). Kalau cuma mau CSS/JS tanpa backend: `sudo SKIP_MUSIC=1 SKIP_LEADERBOARD=1 SKIP_WIDGETS=1 ./install.sh`.

> **Panel lu ga di `/var/www/pterodactyl`?** Tentuin folder-nya:
> ```bash
> sudo PANEL_DIR=/var/www/panel ./install.sh
> ```
> Cara cek letak panel: cari folder yang ada file `artisan`, misal `ls /var/www/*/artisan`.

### Step 5 — Chat Room (ikut otomatis)

`quick-install.sh` (tanpa `--no-chat`) sudah memasang Chat Room. Kalau install manual lewat `install.sh`, jalankan **setelah**-nya:

```bash
sudo ./chat-install.sh
```

> ℹ️ Orb musik dan leaderboard sudah otomatis aktif dari `install.sh` (musik per akun, leaderboard global top 20).
> ℹ️ Chat Room bisa dipakai semua user login buat kirim pesan. Admin panel punya akses tambahan: hapus pesan siapa aja dan mute user (10m/1j/24j).
> ⚠️ Chat nyentuh **app code panel** (controller/model/migration/route) + bikin 3 tabel DB (`chat_*`). Lewati dengan `--no-chat`; tema tetap jalan normal (tombol chat di orb cuma diem).

### Step 6 — Bersihin cache view (kalau installer ga kebaca perubahan)

```bash
cd /var/www/pterodactyl        # masuk ke folder panel lu
sudo -u www-data php artisan view:clear
```

### Step 7 — Buang cache browser

- HP: buka panel di **tab Incognito**, atau
- Hapus cache: Chrome → ⋮ → Settings → Privacy → *Clear browsing data* → centang **Cached images and files**
- Laptop: **Ctrl+Shift+R** di halaman panel

> Lewat **Cloudflare** proxy? File tema pakai query `?v=` jadi biasanya langsung tembus. Kalau masih ga muncul: Cloudflare dashboard → Caching → *Purge Cache* (purge everything sekali aja).

### Step 8 — Cek hasil

| Halaman | Yang harus keliatan |
|---|---|
| `/auth/login` | Globe titik 3D + ripple pas disentuh |
| Dashboard | 4 widget glass di atas daftar server (Status Jaringan, Server Saya, Kuota, Traffic Pengunjung) + daftar server glass |
| Navbar dashboard | Ikon 🏆 leaderboard → Top 10/20 CPU/RAM/Disk live |
| Halaman server | Bar progress warna-warni di stats |
| Pojok kanan bawah | Orb menu (tap → Chat Room 💬 / Shop Bot 🛍️ / Telegram ✈️ / Musik 🎵) |
| `/admin` | Orb juga muncul + menu **Widget & Pengumuman** buat atur island pengumuman di dashboard & halaman server |
| Orb → Musik | Upload lagu baru → muncul di playlist akun; hapus → hilang permanen setelah refresh |

---

## 🔄 Update tema ke versi terbaru

```bash
cd pterodactyl-theme
git pull
sudo ./install.sh          # tema + musik + leaderboard + widget + orb admin
sudo ./chat-install.sh     # chat (sudah ikut quick-install default)
```
Atau lewat quick-install (tag baru): unduh ulang skrip dari tag terbaru, lalu `sudo bash /tmp/pti.sh --yes --ref <tag-baru>`.

> `chat-install.sh`, `music-install.sh`, `leaderboard-install.sh`, dan `widgets-install.sh` idempotent — aman dijalankan ulang, dan WAJIB dijalankan lagi **setelah upgrade panel** (upgrade panel nimpa `routes/base.php`, bikin route chat/musik/leaderboard ilang → 404). `install.sh` sudah otomatis memanggil music + leaderboard + widget; kalau mau ulang backend tertentu: `sudo ./music-install.sh` / `sudo ./leaderboard-install.sh` / `sudo ./widgets-install.sh`.
> Kalau pakai **Panel Roles**, jalankan juga `sudo ./roles-install.sh --yes --main-admin-id <ID>` setelah upgrade panel (file inti bisa tertimpa). Aman diulang.

Lalu hard refresh browser lagi (file tema selalu naik versi `?v=`-nya).

## 🗑 Uninstall (balik default)

**Kalau dulu install lewat `quick-install.sh`** (tidak punya folder repo), pakai ini:
```bash
# lihat rencana dulu
curl -fsSL https://raw.githubusercontent.com/alfathzero/pterodactyl-theme/v1.1.15/quick-uninstall.sh -o /tmp/ptu.sh
bash /tmp/ptu.sh --dry-run

# hapus tema + roles + gembok + maintenance + Chat Room + Foto Profil
# (tabel chat, data role, file avatar, & kolom profil TIDAK di-drop)
sudo bash /tmp/ptu.sh --yes

# hapus total: drop tabel/kolom roles + state maintenance + tabel chat_* + data profil + folder musik
sudo bash /tmp/ptu.sh --yes --purge-all --purge-music
```

**Kalau punya folder repo:**
```bash
cd pterodactyl-theme
sudo ./chat-uninstall.sh    # hapus Chat Room dulu (opsional, tabel disimpan)
sudo ./profile-uninstall.sh # cabut Foto Profil (avatar + kolom disimpan)
sudo ./profile-uninstall.sh --purge # hapus avatar + kolom + migration
sudo ./roles-uninstall.sh --yes               # cabut Panel Roles, data role tetap
sudo ./roles-uninstall.sh --yes --purge-roles # hapus total tabel/kolom role
sudo ./uninstall.sh         # tema + musik + leaderboard + widget + patch admin
```
Template asli (yang ke-backup `*.bak-theme` pas install) dibalikin, file tema dihapus. `chat-uninstall.sh` restore `routes/base.php`, buang file backend chat, & (kalau lu mau) drop tabel `chat_*`. File musik **tetap disimpan** — hapus permanen dengan:
```bash
sudo ./music-uninstall.sh --purge-files
```
Cache leaderboard juga tetap disimpan; hapus dengan `sudo ./leaderboard-uninstall.sh --purge-data`.
Pengumuman dashboard juga tetap disimpan di `storage/app/announcement.json`. Hapus manual kalau mau bersih total.

## 🛠 Troubleshooting

| Masalah | Solusi |
|---|---|
| `[!] Panel ga ketemu` | Jalanin pakai `PANEL_DIR=/lokasi/panel sudo -E ./install.sh` |
| `/admin` 500 setelah pasang / uninstall tema | Sisa menu/orb/route widget di layout admin. Jalankan `curl -fsSL https://raw.githubusercontent.com/alfathzero/pterodactyl-theme/v1.1.15/fix-admin.sh \| sudo bash` atau `sudo ./fix-admin.sh`. Versi baru juga otomatis bersihin pas install/uninstall |
| Server status kuning + leaderboard 0 online | Bukan tema. Wings/node belum konek ke panel. Cek `sudo -u www-data php artisan leaderboard:collect -v`, `crontab -u www-data -l`, `systemctl status cron`, `systemctl status wings --no-pager`. Kalau collector bilang gagal ke Wings: cek FQDN node, port, token, firewall, SSL |
| Tema muncul separo / lama | Cache view: `sudo -u www-data php artisan view:clear` + purge cache browser/Cloudflare |
| Orb player ga mau muter lagu | Format harus mp3/m4a/ogg/wav/flac/aac dan ukuran maks 64 MB per file |
| Musik 401 / minta login | Orb musik butuh login. Refresh halaman setelah login |
| Musik 403 / "bukan milik akun" | Playlist memang per akun — lagu itu milik akun lain. Login yang benar |
| Musik 419 / upload-hapus gagal | Sesi/token expired. Hard refresh, login ulang, coba lagi |
| Hapus lagu balik lagi setelah refresh | Pastikan orb v11+ (hard refresh). Versi lama hapus tanpa nunggu server |
| Orb ga muncul di `/admin` | `sudo ./admin-patch.sh` lalu `php artisan view:clear` |
| Chat Room 404 / tombol chat diem | Habis upgrade panel? `sudo ./chat-install.sh` lagi (route-nya ke-timpa). Kalau tombol diem doang: `chat-install.sh` belum pernah dijalankan |
| Chat `405` — POST `chat/messages` not supported | Backend chat belum dipasang (UI selalu tampil). Jalankan `sudo ./chat-install.sh` atau install ulang (chat ikut default; jangan pakai `--no-chat`). Kalau sudah pernah, pastikan `require __DIR__ . '/chat.php';` di `routes/base.php` ada **sebelum** catch-all SPA |
| Musik 404 setelah upgrade panel | `sudo ./music-install.sh` lagi (route musik ke-timpa upgrade) |
| Leaderboard kosong / "data lama" | Cron collector belum jalan. Tes manual: `sudo -u www-data php artisan leaderboard:collect` |
| Leaderboard 404 setelah upgrade panel | `sudo ./leaderboard-install.sh` lagi (route + cron ke-timpa upgrade) |
| Widget dashboard ga muncul | `sudo ./widgets-install.sh` lagi habis upgrade panel, lalu hard refresh. Cek endpoint: `/widgets/data` harus balikin JSON |
| Widget "Nunggu history collector" | Collector belum jalan 2x. Tunggu 1–2 menit atau tes `sudo -u www-data php artisan leaderboard:collect` |
| VPS Real-Time beku / garis grafik flat di bawah | Jam VPS sempat maju lalu dikoreksi (reboot/NTP), jadi titik history terakhir "masa depan" dan cache nyangkut. v1.1.1+ auto-buang titik itu. Fix manual: `timedatectl set-ntp true`, hapus `storage/app/vps-history.json`, lalu `redis-cli --scan --pattern "widgets:vps" \| xargs -r redis-cli del` |
| Foto profil ga bisa diupload / kartu tidak muncul | Versi lama install tanpa `--profile`. Mulai v1.1.15 profil ikut default; kalau pakai `--no-profile`, jalankan `sudo ./profile-install.sh`. Pastikan `php-gd` ada (`php -m \| grep gd`). Maks 2 MB, format jpg/png/webp/gif |
| Status Jaringan 0 online padahal server jalan | Collector gagal ambil data Wings. Cek cron `leaderboard:collect` / jalanin manual. Collector sekarang nggak nimpa data lama kalau semua request Wings gagal |
| Traffic pengunjung selalu 0 | Pastiin `CACHE_DRIVER=redis` dan Redis jalan. Cek `redis-cli ping`. Middleware `TrackVisitor` harus terdaftar di `app/Http/Kernel.php` (jalanin ulang `widgets-install.sh` kalau habis upgrade panel) |
| Island pengumuman ga muncul | Pastiin toggle **Tampilkan di dashboard** aktif dan tanggal berakhir belum lewat. Island muncul di dashboard dan semua halaman server |
| Island ga muncul di halaman server | Hard refresh (asset `custom-widgets.js?v=7`). Kalau masih ga ada, cek console browser error + pastiin `/widgets/announcement` balikin JSON saat login |
| Pengumuman sudah di-X tapi muncul lagi | X nyimpen status tutup per user (`dw_dismiss_<id>`). Pengumuman bakal muncul lagi cuma kalau judul/isi diganti admin (ID baru) |
| Prompt izin notifikasi ga muncul | Pastiin ada pengumuman aktif, buka dashboard, dan browser support Notification. Prompt cuma muncul sekali per sesi per pengumuman |
| Notifikasi pengumuman ga masuk | Cek izin situs: ikon 🔒 / ⓘ di address bar → Notifikasi → **Izinkan**. Kalau pernah diblokir, harus diaktifin manual dari situ |
| Notif cuma masuk pas panel kebuka | Itu batasan notifikasi lokal (service worker tanpa Web Push). Buat notif saat panel ditutup butuh VAPID + `minishlink/web-push` + tabel subscription |
| Ikon trophy ga muncul | Hard refresh; pastikan `custom-leaderboard.js?v=1` ke-load dan layout base tema masih aktif |
| Chat ga mau kirim (429) | Rate limit: 40 pesan/menit atau kedetect spam — tunggu sebentar |
| Chat gagal kirim pesan panjang | Maksimal **2000 karakter**. Pesan >2000 ditolak server (sekarang alasannya muncul di toast) |
| Chat error 419 / "Sesi kedaluwarsa" | Token sesi expired (halaman kebuka kelamaan) — refresh halaman lalu kirim lagi |
| Habis upgrade panel tema ilang | Wajar, blade ke-overwrite. Tinggal `git pull && sudo ./install.sh && sudo ./chat-install.sh` lagi |

## Struktur

```
assets/        custom-auth-3d.css|js   -> public/assets/ (login)
               custom-stats.js         -> public/assets/ (bar progress console)
               custom-orb.css|js       -> public/assets/ (orb menu: chat/shop/tg/musik + player)
               custom-chat.css|js      -> public/assets/ (window chat)
               custom-widgets.css|js   -> public/assets/ (widget dashboard + island pengumuman + notifikasi)
               custom-profile.css|js   -> public/assets/ (upload foto profil + avatar navbar)
               custom-anim.css         -> public/assets/ (tema + animasi global)
chat/          app/ + database/ + routes/  -> app code panel (ChatController, models, migration, route, prune command)
               sw-notify.js            -> public/sw-notify.js (service worker notifikasi chat + pengumuman)
music/         app/Http/Controllers/Music/MusicUploadController.php -> app code panel (playlist per akun + stream privat)
               routes/music.php        -> routes/music.php (route playlist/upload/stream/hapus)
leaderboard/   app/Http/Controllers/LeaderboardController.php -> endpoint top 10/20
               app/Console/Commands/CollectLeaderboardCommand.php -> collector resource Wings
               routes/leaderboard.php  -> routes/leaderboard.php (route /leaderboard/servers)
widgets/       app/Http/Controllers/WidgetController.php -> endpoint /widgets/data + /widgets/announcement
               app/Http/Controllers/Admin/WidgetController.php -> simpan pengumuman dashboard
               app/Http/Middleware/TrackVisitor.php -> hitung traffic pengunjung (Redis)
               resources/views/admin/widgets/index.blade.php -> form pengumuman di /admin
               routes/widgets.php      -> routes/widgets.php (route /widgets/data + /widgets/announcement)
templates/     base-core.blade.php     -> resources/views/templates/base/core.blade.php
               auth-core.blade.php     -> resources/views/templates/auth/core.blade.php
install.sh            installer tema (assets + template + patch admin + musik + leaderboard + widget)
quick-install.sh      installer instan: download tag + verifikasi SHA256SUMS + dry-run + rollback
quick-uninstall.sh    hapus tema dari jarak jauh: tag pin + verifikasi + opsi chat/profile/musik
roles-install.sh      pasang Panel Roles + isolasi user/server (opt-in, wajib --main-admin-id)
roles-uninstall.sh    cabut Panel Roles (data tetap; --purge-roles drop tabel/kolom)
roles/                modul clean-room: trait isolasi, PanelRoleGate, AdminRoleGuard, RoleController, view, migration
maintenance-install.sh   pasang Maintenance Mode (lock web + API panel, Wings tetap hidup)
maintenance-uninstall.sh cabut Maintenance Mode (info tetap; --purge hapus state)
maintenance.sh        on/off/status + ubah info maintenance dari CLI
maintenance/          app/ + resources/views + routes/ -> halaman lock gelap, setting admin, middleware MaintenanceLock
fix-admin.sh          bersihin sisa tema di layout /admin (menu widget, orb, route, TrackVisitor)
admin-patch.sh        pasang/cabut orb di layout admin (`--remove`), aman buat upgrade
music-install.sh      installer backend musik per akun (controller + route + storage privat)
music-uninstall.sh    cabut backend musik (file lagu tetap; `--purge-files` hapus permanen)
leaderboard-install.sh   installer leaderboard + collector + cron tiap menit
leaderboard-uninstall.sh cabut leaderboard + cron (`--purge-data` hapus cache)
widgets-install.sh    installer widget dashboard + halaman pengumuman (idempotent)
widgets-uninstall.sh  cabut widget dashboard (pengumuman tetap disimpan)
chat-install.sh       installer Chat Room (app code + DB, idempotent; jalankan lagi habis upgrade panel)
chat-uninstall.sh     buang Chat Room (restore route, hapus file, opsional drop tabel)
uninstall.sh          restore tema dari backup
```

## Catatan

- `templates/base-core.blade.php` mengandung blok **SANO NEON** (toast "Selamat Pagi/Siang/Malam, Hai <user> 👋" neon) di dalam `@section('container')`. Mau buang? Hapus bagian di antara `{{-- START: SANO NEON --}}` sampai `{{-- END: SANO NEON --}}`.
- Playlist musik sekarang **per akun dan disimpan di server** (`storage/app/music/playlist.json`). File lagu privat, hanya bisa di-stream lewat `/music/stream/{file}` setelah login dan hanya oleh pemiliknya (admin utama boleh moderasi). Kuota 25 lagu / 300 MB per akun.
- File lagu lama dari versi publik otomatis dimigrasi ke storage privat dengan `owner_id: 0` (tersembunyi). Untuk mengklaim/menghapusnya, edit `playlist.json` atau jalankan `music-uninstall.sh --purge-files`.
- Link Shop Bot wajib diisi saat install dan disimpan di `public/assets/custom-theme-config.js` (`window.PTERO_CFG.shopUrl`). Tidak ada default: kalau kosong, tombol shop tidak ditampilkan. Ikon shop sekarang SVG toko bawaan di `custom-orb.js` (tidak bawa foto profil bot). Link Developer (`TG_URL`) tetap di `custom-orb.js`.
- **Foto profil**: setiap user bisa upload dari halaman `/account` (kartu "Foto Profil" paling atas). Foto di-crop center + resize ke 256×256 JPEG via GD, disimpan di `storage/app/private/avatars/{user_id}.jpg` (privat, butuh login buat akses lewat `/profile/avatar/{id}`). Avatar otomatis muncul di **chat room** (avatar bulat per pesan, fallback inisial gradient kalau belum upload) dan **navbar** (ganti ikon akun). Admin bisa lihat avatar user lain, user biasa cuma bisa lihat sendiri. `profile-install.sh` menambahkan migration (`avatar_path` di tabel `users`), controller `ProfileAvatarController`, route `routes/profile.php`, dan patch `User.php` (fillable + accessor `avatar_url`). **Ikut default `quick-install.sh`** sejak v1.1.15; lewati dengan `--no-profile`. Butuh `php-gd`.

- Widget dashboard ambil data dari satu endpoint `/widgets/data` (cache global 60 detik). Status online ikut cache `leaderboard.json`; history sparkline di `storage/app/leaderboard-history.json` (60 titik terakhir, ditulis collector tiap menit). Pengumuman disimpan di `storage/app/announcement.json` dan diedit dari `/admin` → **Widget & Pengumuman**. Traffic pengunjung dihitung middleware `TrackVisitor` dan disimpan di Redis.

### Traffic pengunjung

- Middleware `app/Http/Middleware/TrackVisitor.php` menghitung **pageview** tiap request halaman HTML (GET, status 200). Endpoint JSON (`/widgets/*`, `/api/*`) dan aset statis tidak ikut dihitung.
- **Pengunjung online** = pengunjung unik yang aktif dalam **5 menit terakhir**. Heartbeat diambil dari polling `/widgets/data` (dashboard) dan `/widgets/announcement` (halaman server/lain) tiap 60 detik, jadi tab panel yang masih kebuka tetap kelihatan online walau cuma diem.
- **Pengunjung unik** dihitung per akun (`u:<id>`) atau per sesi browser (`s:<hash>`), bukan per IP — aman buat panel di belakang NAT/proxy.
- Data disimpan di Redis: `traffic:online` (sorted set), `traffic:views:d:*` / `traffic:uv:d:*` (harian, 40 hari), `traffic:views:w:*` / `traffic:uv:w:*` (mingguan, 15 hari), `traffic:views:h:*` (per jam, 3 hari buat sparkline 24 jam).
- Butuh `CACHE_DRIVER=redis` (default panel Pterodactyl). Kalau Redis mati, widget traffic balikin 0 tanpa bikin panel error.
- Uninstall widget juga mencabut middleware dari `Kernel.php`, tapi key `traffic:*` di Redis dibiarkan sampai expired otomatis.

### Notifikasi pengumuman

- **Island pengumuman** tampil melayang di atas (fixed, body-mounted) di dashboard **dan semua halaman server** (console, files, databases, dll). Tap header buat buka/tutup detail, tombol **X** buat hapus pengumuman buat user itu, dan status tutupnya pakai kunci yang sama (`dw_dismiss_<id>`) — kalau ditutup di dashboard, hilang juga di halaman server sampai isi pengumuman diganti.
- Pas ada pengumuman aktif, user bakal lihat **modal izin notifikasi** di dashboard. Tombol **🔔 Aktifkan Notifikasi** ada di bagian detail island (kalau izin masih default). Tombol itu memanggil `Notification.requestPermission()` — izin browser cuma bisa diminta lewat klik user, jadi nggak bisa dipaksa tanpa gesture.
- Setelah izin **granted**, notif browser muncul **sekali per ID pengumuman** (disimpan di `localStorage` key `dw_notif_seen_<id>`). Kalau admin ganti isi pengumuman, ID baru otomatis dibuat → notif muncul lagi.
- Klik notif → service worker fokusin tab panel dan minta halaman aktif buka + sorot island pengumuman (`postMessage` tipe `pterowidget:open`), baik di dashboard maupun halaman server.
- Kalau izin **denied**, modal (dashboard) atau toast (halaman server) nampilin cara aktifin manual (ikon 🔒 / ⓘ di address bar → Notifikasi → Izinkan). Browser nggak ngasih prompt kedua.
- Polling pengumuman di halaman selain dashboard pakai endpoint ringan `/widgets/announcement` tiap 60 detik, lalu island di-render/di-refresh tanpa reload halaman.
- Mau kirim ulang notif buat pengumuman yang sama? Ubah sedikit judul/teksnya — admin otomatis bikin ID baru, jadi notif muncul lagi (notif cuma sekali per ID).
- **Batasan:** ini notifikasi lokal lewat service worker, jadi cuma muncul **selama panel masih kebuka di suatu tab** (boleh di background). Notif saat panel ditutup total butuh **Web Push** (VAPID key, package `minishlink/web-push`, tabel subscription per user, queue worker).
- `sw-notify.js` sudah punya handler `push` (siap dipakai kalau nanti Web Push dipasang), tapi belum ada subscription/VAPID jadi belum aktif.
- Leaderboard server disimpan di `storage/app/leaderboard.json`, dikumpulkan cron `leaderboard:collect` tiap menit (request paralel ke Wings). Frontend cuma baca cache + auto-refresh 10 detik. Server offline/stopped tidak masuk ranking. Skor tidak digabung — ranking langsung per tab CPU/RAM/Disk.
- Selector animasi dashboard pakai `a[href^="/server/"]:has(.status-bar)` biar ga kena link file manager (itu bug lama, udah dibenerin).

## Lisensi

MIT — pakai, modifikasi, sebar bebas. Attribution dihargai 🤙
