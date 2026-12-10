<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Maintenance &middot; {{ $state['brand'] ?: config('app.name') }}</title>
    <style>
        :root {
            --bg-1: #060a12;
            --bg-2: #0c1322;
            --panel: rgba(16, 24, 40, 0.78);
            --line: rgba(148, 163, 184, 0.20);
            --line-strong: rgba(148, 163, 184, 0.34);
            --text: #e9effb;
            --muted: #98a6c2;
            --mint: #8be9c0;
            --sun: #ffd479;
            --blue: #9db7ff;
            --rose: #ff9fb2;
        }

        * { box-sizing: border-box; }

        body {
            margin: 0;
            min-height: 100dvh;
            padding: 40px 20px;
            font-family: "Inter", "Segoe UI", system-ui, -apple-system, sans-serif;
            color: var(--text);
            background:
                radial-gradient(1000px 700px at 8% -10%, rgba(157, 183, 255, 0.14), transparent 60%),
                radial-gradient(900px 650px at 95% 5%, rgba(139, 233, 192, 0.12), transparent 58%),
                linear-gradient(160deg, var(--bg-1), var(--bg-2));
        }

        .wrap {
            width: min(1180px, 100%);
            margin: 0 auto;
        }

        .topbar {
            display: flex;
            flex-wrap: wrap;
            align-items: center;
            justify-content: space-between;
            gap: 16px;
            margin-bottom: 26px;
        }

        .title h1 {
            margin: 0 0 6px;
            font-size: clamp(24px, 4vw, 32px);
            letter-spacing: -0.02em;
            background: linear-gradient(100deg, #ffffff 10%, var(--mint) 55%, var(--sun));
            -webkit-background-clip: text;
            background-clip: text;
            color: transparent;
        }

        .title p { margin: 0; color: var(--muted); font-size: 14px; }

        .badge {
            display: inline-flex;
            align-items: center;
            gap: 8px;
            padding: 9px 16px;
            border-radius: 999px;
            font-size: 12px;
            font-weight: 800;
            letter-spacing: 0.14em;
            text-transform: uppercase;
            border: 1px solid var(--line-strong);
            background: rgba(148, 163, 184, 0.10);
            color: var(--muted);
        }

        .badge.on {
            color: var(--mint);
            border-color: rgba(139, 233, 192, 0.40);
            background: rgba(139, 233, 192, 0.10);
        }

        .badge .dot {
            width: 8px;
            height: 8px;
            border-radius: 50%;
            background: currentColor;
            box-shadow: 0 0 12px currentColor;
        }

        .layout {
            display: grid;
            grid-template-columns: minmax(0, 1.15fr) minmax(0, 0.85fr);
            gap: 22px;
            align-items: start;
        }

        .card {
            background: var(--panel);
            border: 1px solid var(--line);
            border-radius: 22px;
            padding: 26px;
            box-shadow: 0 30px 80px rgba(2, 6, 14, 0.45);
            backdrop-filter: blur(16px);
        }

        .card h2 {
            margin: 0 0 18px;
            font-size: 17px;
            letter-spacing: 0.02em;
        }

        .notice {
            margin-bottom: 18px;
            padding: 12px 16px;
            border-radius: 12px;
            font-size: 13.5px;
            color: var(--mint);
            background: rgba(139, 233, 192, 0.10);
            border: 1px solid rgba(139, 233, 192, 0.30);
        }

        .notice.warn {
            color: var(--sun);
            background: rgba(255, 212, 121, 0.10);
            border-color: rgba(255, 212, 121, 0.32);
        }

        .grid-2 {
            display: grid;
            grid-template-columns: 1fr 1fr;
            gap: 14px 16px;
        }

        .field { display: block; margin-bottom: 16px; }
        .field:last-child { margin-bottom: 0; }

        .field > span {
            display: block;
            margin-bottom: 6px;
            font-size: 12px;
            font-weight: 700;
            letter-spacing: 0.06em;
            text-transform: uppercase;
            color: var(--muted);
        }

        .field input[type="text"],
        .field input[type="number"],
        .field textarea {
            width: 100%;
            padding: 12px 14px;
            border-radius: 12px;
            border: 1px solid var(--line-strong);
            background: rgba(6, 10, 18, 0.72);
            color: var(--text);
            font-size: 14px;
            font-family: inherit;
            outline: none;
            transition: border-color 0.2s ease, box-shadow 0.2s ease;
        }

        .field textarea { min-height: 84px; resize: vertical; }

        .field input:focus,
        .field textarea:focus {
            border-color: rgba(139, 233, 192, 0.65);
            box-shadow: 0 0 0 3px rgba(139, 233, 192, 0.13);
        }

        .hint { margin-top: 6px; font-size: 11.5px; color: rgba(152, 166, 194, 0.75); }

        .actions {
            display: flex;
            flex-wrap: wrap;
            gap: 10px;
            margin-top: 22px;
        }

        .btn {
            display: inline-flex;
            align-items: center;
            justify-content: center;
            gap: 8px;
            padding: 12px 20px;
            border-radius: 12px;
            border: 1px solid var(--line-strong);
            background: rgba(148, 163, 184, 0.10);
            color: var(--text);
            font-size: 14px;
            font-weight: 700;
            text-decoration: none;
            cursor: pointer;
            transition: transform 0.15s ease, border-color 0.2s ease, opacity 0.2s ease;
        }

        .btn:hover { transform: translateY(-1px); border-color: rgba(148, 163, 184, 0.55); }

        .btn.primary {
            border: 0;
            color: #07130f;
            background: linear-gradient(100deg, var(--mint), #b8f0d8);
        }

        .btn.primary:hover { box-shadow: 0 12px 30px rgba(139, 233, 192, 0.24); }

        .btn.danger {
            color: var(--rose);
            border-color: rgba(255, 159, 178, 0.40);
            background: rgba(255, 159, 178, 0.10);
        }

        .btn.ghost { background: transparent; }

        .preview-frame {
            width: 100%;
            height: 520px;
            border: 1px solid var(--line);
            border-radius: 16px;
            background: #060a12;
            overflow: hidden;
        }

        .preview-frame iframe {
            width: 100%;
            height: 100%;
            border: 0;
            display: block;
        }

        .meta-list {
            margin: 0;
            padding: 0;
            list-style: none;
            font-size: 13px;
            color: var(--muted);
        }

        .meta-list li {
            display: flex;
            justify-content: space-between;
            gap: 12px;
            padding: 9px 0;
            border-bottom: 1px dashed rgba(148, 163, 184, 0.16);
        }

        .meta-list li:last-child { border-bottom: 0; }
        .meta-list b { color: var(--text); font-weight: 600; }

        @media (max-width: 900px) {
            .layout { grid-template-columns: 1fr; }
            .grid-2 { grid-template-columns: 1fr; }
            .preview-frame { height: 420px; }
        }

        @media (max-width: 520px) {
            body { padding: 24px 14px; }
            .card { padding: 20px; border-radius: 18px; }
            .actions .btn { flex: 1 1 100%; }
        }
    </style>
</head>
<body>
    <div class="wrap">
        <div class="topbar">
            <div class="title">
                <h1>Maintenance</h1>
                <p>Atur tampilan dan status pemeliharaan panel.</p>
            </div>
            <span class="badge {{ $state['enabled'] ? 'on' : '' }}">
                <span class="dot"></span>
                {{ $state['enabled'] ? 'Aktif' : 'Nonaktif' }}
            </span>
        </div>

        @if(session('maintenance_status'))
            <div class="notice">{{ session('maintenance_status') }}</div>
        @endif

        @if($state['enabled'])
            <div class="notice warn">
                Maintenance aktif. Hanya admin bypass yang bisa mengakses panel.
            </div>
        @endif

        <div class="layout">
            <div class="card">
                <h2>Info Halaman</h2>

                <form method="POST" action="{{ route('maintenance.admin.update') }}">
                    @csrf

                    <div class="grid-2">
                        <label class="field">
                            <span>Judul</span>
                            <input type="text" name="title" value="{{ old('title', $state['title']) }}" maxlength="120" required>
                        </label>
                        <label class="field">
                            <span>Badge</span>
                            <input type="text" name="badge" value="{{ old('badge', $state['badge']) }}" maxlength="60">
                        </label>
                    </div>

                    <label class="field">
                        <span>Pesan</span>
                        <textarea name="message" maxlength="1000" required>{{ old('message', $state['message']) }}</textarea>
                    </label>

                    <div class="grid-2">
                        <label class="field">
                            <span>Brand</span>
                            <input type="text" name="brand" value="{{ old('brand', $state['brand']) }}" maxlength="120">
                        </label>
                        <label class="field">
                            <span>ETA</span>
                            <input type="text" name="eta" value="{{ old('eta', $state['eta']) }}" maxlength="120" placeholder="Contoh: 30 menit lagi">
                        </label>
                    </div>

                    <label class="field">
                        <span>Progress (%)</span>
                        <input type="number" name="progress" min="0" max="100" value="{{ old('progress', $state['progress']) }}" placeholder="Kosongkan untuk animasi berjalan">
                        <div class="hint">Kosongkan untuk progress indeterminate.</div>
                    </label>

                    <label class="field">
                        <span>ID Admin Bypass</span>
                        <input type="text" name="admin_ids" value="{{ old('admin_ids', implode(', ', $state['admin_ids'])) }}" maxlength="2000">
                        <div class="hint">Pisahkan dengan koma. Minimal satu ID agar panel tetap bisa dibuka.</div>
                    </label>

                    <label class="field">
                        <span>IP Whitelist (opsional)</span>
                        <textarea name="allow_ips" maxlength="4000" placeholder="Satu IP per baris">{{ old('allow_ips', implode("\n", $state['allow_ips'])) }}</textarea>
                        <div class="hint">Boleh wildcard, contoh 10.0.0.*.</div>
                    </label>

                    <div class="actions">
                        <button type="submit" class="btn primary">Simpan Info</button>
                        <a href="{{ route('maintenance.show') }}" target="_blank" rel="noopener" class="btn ghost">Lihat Halaman</a>
                    </div>
                </form>
            </div>

            <div>
                <div class="card" style="margin-bottom: 22px;">
                    <h2>Status</h2>
                    <form method="POST" action="{{ route('maintenance.admin.toggle') }}">
                        @csrf
                        <div class="actions" style="margin-top: 0;">
                            <button type="submit" class="btn {{ $state['enabled'] ? 'danger' : 'primary' }}">
                                {{ $state['enabled'] ? 'Matikan Maintenance' : 'Aktifkan Maintenance' }}
                            </button>
                        </div>
                    </form>

                    <ul class="meta-list" style="margin-top: 18px;">
                        <li><span>Progress</span><b>{{ $state['progress'] === null ? 'Indeterminate' : $state['progress'] . '%' }}</b></li>
                        <li><span>Admin bypass</span><b>{{ implode(', ', $state['admin_ids']) }}</b></li>
                        <li><span>IP whitelist</span><b>{{ empty($state['allow_ips']) ? '-' : implode(', ', $state['allow_ips']) }}</b></li>
                        <li><span>Update terakhir</span><b>{{ $state['updated_at'] ?: '-' }}</b></li>
                    </ul>
                </div>

                <div class="card">
                    <h2>Preview</h2>
                    <div class="preview-frame">
                        <iframe src="{{ route('maintenance.show') }}" title="Preview halaman maintenance" loading="lazy"></iframe>
                    </div>
                </div>
            </div>
        </div>
    </div>
</body>
</html>
