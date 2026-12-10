<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="csrf-token" content="{{ csrf_token() }}">
    <meta name="robots" content="noindex, nofollow">
    <title>{{ $title }} &middot; {{ $brand }}</title>
    <style>
        :root {
            --bg-1: #060a12;
            --bg-2: #0c1322;
            --card: rgba(16, 24, 40, 0.74);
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

        html, body { height: 100%; }

        body {
            margin: 0;
            font-family: "Inter", "Segoe UI", system-ui, -apple-system, sans-serif;
            color: var(--text);
            background:
                radial-gradient(1100px 700px at 12% -10%, rgba(157, 183, 255, 0.16), transparent 60%),
                radial-gradient(900px 650px at 92% 8%, rgba(139, 233, 192, 0.13), transparent 58%),
                radial-gradient(800px 700px at 50% 115%, rgba(255, 212, 121, 0.10), transparent 60%),
                linear-gradient(160deg, var(--bg-1), var(--bg-2));
            min-height: 100dvh;
            display: grid;
            place-items: center;
            overflow: hidden;
            padding: 28px 18px;
        }

        .scene {
            position: fixed;
            inset: 0;
            pointer-events: none;
            overflow: hidden;
            z-index: 0;
        }

        .shape {
            position: absolute;
            display: block;
            filter: blur(0.5px);
            opacity: 0.55;
            animation: float 11s ease-in-out infinite;
        }

        .shape.circle {
            border-radius: 50%;
            border: 1px solid var(--line-strong);
            background: radial-gradient(circle at 35% 30%, rgba(255, 255, 255, 0.14), transparent 65%);
        }

        .shape.square {
            border-radius: 22px;
            border: 1px solid var(--line-strong);
            background: linear-gradient(150deg, rgba(255, 255, 255, 0.10), transparent);
        }

        .shape.s1 { width: 140px; height: 140px; left: 8%; top: 16%; animation-delay: -1s; }
        .shape.s2 { width: 70px; height: 70px; left: 18%; bottom: 14%; animation-delay: -4s; }
        .shape.s3 { width: 170px; height: 170px; right: 9%; top: 12%; animation-delay: -2.5s; }
        .shape.s4 { width: 62px; height: 62px; right: 20%; bottom: 18%; animation-delay: -6s; }
        .shape.s5 { width: 96px; height: 96px; left: 44%; top: 7%; animation-delay: -3.2s; }
        .shape.s6 { width: 120px; height: 120px; right: 33%; bottom: 6%; animation-delay: -5.4s; }

        .shape.s1 { border-color: rgba(157, 183, 255, 0.40); }
        .shape.s2 { border-color: rgba(139, 233, 192, 0.45); }
        .shape.s3 { border-color: rgba(255, 212, 121, 0.35); }
        .shape.s4 { border-color: rgba(255, 159, 178, 0.40); }
        .shape.s5 { border-color: rgba(139, 233, 192, 0.35); }
        .shape.s6 { border-color: rgba(157, 183, 255, 0.30); }

        .card {
            position: relative;
            z-index: 2;
            width: min(560px, 100%);
            padding: 46px 40px 34px;
            border-radius: 28px;
            background: var(--card);
            border: 1px solid var(--line);
            box-shadow:
                0 1px 0 rgba(255, 255, 255, 0.06) inset,
                0 40px 90px rgba(2, 6, 14, 0.65),
                0 0 0 1px rgba(2, 6, 14, 0.40);
            backdrop-filter: blur(18px);
            -webkit-backdrop-filter: blur(18px);
            text-align: center;
            animation: rise 0.7s cubic-bezier(0.22, 1, 0.36, 1) both;
        }

        .gear-wrap {
            position: relative;
            width: 118px;
            height: 118px;
            margin: 0 auto 20px;
            display: grid;
            place-items: center;
        }

        .gear-halo {
            position: absolute;
            inset: -16px;
            border-radius: 50%;
            background: radial-gradient(circle, rgba(139, 233, 192, 0.18), transparent 68%);
            animation: pulse 3.6s ease-in-out infinite;
        }

        .gear-svg {
            width: 100%;
            height: 100%;
            color: var(--mint);
            filter: drop-shadow(0 8px 24px rgba(139, 233, 192, 0.22));
        }

        .gear-spin {
            transform-origin: 60px 60px;
            animation: spin 14s linear infinite;
        }

        .bolt {
            position: absolute;
            width: 30px;
            height: 30px;
            color: var(--sun);
            filter: drop-shadow(0 0 12px rgba(255, 212, 121, 0.55));
            animation: boltPulse 3.6s ease-in-out infinite;
        }

        .badge {
            display: inline-block;
            margin: 0 auto 14px;
            padding: 7px 16px;
            border-radius: 999px;
            font-size: 11px;
            font-weight: 800;
            letter-spacing: 0.24em;
            text-transform: uppercase;
            color: var(--mint);
            background: rgba(139, 233, 192, 0.10);
            border: 1px solid rgba(139, 233, 192, 0.32);
        }

        h1 {
            margin: 0 0 12px;
            font-size: clamp(30px, 6vw, 42px);
            line-height: 1.05;
            letter-spacing: -0.02em;
            background: linear-gradient(100deg, #ffffff 10%, var(--mint) 45%, var(--sun) 90%);
            -webkit-background-clip: text;
            background-clip: text;
            color: transparent;
        }

        .message {
            margin: 0 auto 26px;
            max-width: 420px;
            font-size: 15px;
            line-height: 1.65;
            color: var(--muted);
            white-space: pre-line;
        }

        .bar {
            position: relative;
            width: 100%;
            height: 12px;
            border-radius: 999px;
            background: rgba(148, 163, 184, 0.14);
            border: 1px solid var(--line);
            overflow: hidden;
        }

        .bar .fill {
            display: block;
            height: 100%;
            border-radius: inherit;
            background:
                repeating-linear-gradient(
                    115deg,
                    rgba(255, 255, 255, 0.22) 0 10px,
                    rgba(255, 255, 255, 0.00) 10px 20px
                ),
                linear-gradient(90deg, var(--mint), var(--blue) 55%, var(--sun));
            background-size: 40px 100%, 100% 100%;
            animation: stripes 1.2s linear infinite;
            transition: width 0.6s ease;
        }

        .bar.indeterminate .fill {
            width: 42% !important;
            animation: stripes 1.2s linear infinite, slide 1.8s ease-in-out infinite;
        }

        .bar-meta {
            display: flex;
            justify-content: space-between;
            gap: 12px;
            margin-top: 10px;
            font-size: 12px;
            letter-spacing: 0.04em;
            color: var(--muted);
        }

        .brand {
            margin-top: 30px;
            padding-top: 20px;
            border-top: 1px solid var(--line);
            font-size: 13px;
            font-weight: 700;
            letter-spacing: 0.18em;
            text-transform: uppercase;
            color: rgba(233, 239, 251, 0.55);
        }

        .admin-btn {
            position: fixed;
            right: 18px;
            bottom: 18px;
            z-index: 4;
            padding: 9px 16px;
            border-radius: 999px;
            font-size: 12px;
            font-weight: 700;
            letter-spacing: 0.08em;
            color: rgba(233, 239, 251, 0.62);
            background: rgba(16, 24, 40, 0.72);
            border: 1px solid var(--line);
            cursor: pointer;
            backdrop-filter: blur(10px);
            transition: color 0.2s ease, border-color 0.2s ease, transform 0.2s ease;
        }

        .admin-btn:hover {
            color: var(--text);
            border-color: var(--line-strong);
            transform: translateY(-1px);
        }

        .modal {
            position: fixed;
            inset: 0;
            z-index: 10;
            display: grid;
            place-items: center;
            padding: 20px;
            background: rgba(3, 7, 14, 0.72);
            backdrop-filter: blur(8px);
            opacity: 0;
            visibility: hidden;
            transition: opacity 0.22s ease, visibility 0.22s ease;
        }

        .modal.open { opacity: 1; visibility: visible; }

        .modal-card {
            position: relative;
            width: min(380px, 100%);
            padding: 30px 26px 26px;
            border-radius: 22px;
            background: linear-gradient(160deg, rgba(22, 32, 52, 0.98), rgba(12, 19, 34, 0.98));
            border: 1px solid var(--line-strong);
            box-shadow: 0 30px 80px rgba(2, 6, 14, 0.75);
            transform: translateY(12px) scale(0.98);
            transition: transform 0.22s ease;
        }

        .modal.open .modal-card { transform: translateY(0) scale(1); }

        .modal-card h2 {
            margin: 0 0 18px;
            font-size: 20px;
            letter-spacing: -0.01em;
        }

        .modal-close {
            position: absolute;
            top: 12px;
            right: 14px;
            width: 32px;
            height: 32px;
            border-radius: 50%;
            border: 1px solid var(--line);
            background: transparent;
            color: var(--muted);
            font-size: 20px;
            line-height: 1;
            cursor: pointer;
        }

        .modal-close:hover { color: var(--text); }

        .field { display: block; margin-bottom: 14px; }

        .field span {
            display: block;
            margin-bottom: 6px;
            font-size: 12px;
            font-weight: 600;
            letter-spacing: 0.06em;
            text-transform: uppercase;
            color: var(--muted);
        }

        .field input {
            width: 100%;
            padding: 12px 14px;
            border-radius: 12px;
            border: 1px solid var(--line-strong);
            background: rgba(6, 10, 18, 0.75);
            color: var(--text);
            font-size: 14px;
            outline: none;
            transition: border-color 0.2s ease, box-shadow 0.2s ease;
        }

        .field input:focus {
            border-color: rgba(139, 233, 192, 0.65);
            box-shadow: 0 0 0 3px rgba(139, 233, 192, 0.14);
        }

        .submit {
            width: 100%;
            margin-top: 6px;
            padding: 12px 16px;
            border: 0;
            border-radius: 12px;
            font-size: 14px;
            font-weight: 800;
            letter-spacing: 0.04em;
            color: #07130f;
            background: linear-gradient(100deg, var(--mint), #b8f0d8);
            cursor: pointer;
            transition: transform 0.15s ease, box-shadow 0.2s ease, opacity 0.2s ease;
        }

        .submit:hover { transform: translateY(-1px); box-shadow: 0 12px 30px rgba(139, 233, 192, 0.25); }
        .submit:disabled { opacity: 0.6; cursor: wait; transform: none; }

        .err {
            min-height: 18px;
            margin: 4px 0 8px;
            font-size: 12.5px;
            color: var(--rose);
        }

        .step-hint {
            margin: 0 0 14px;
            font-size: 13px;
            line-height: 1.5;
            color: var(--muted);
        }

        .link-btn {
            display: inline-block;
            margin: 0 0 10px;
            padding: 0;
            border: 0;
            background: transparent;
            color: var(--blue);
            font-size: 12px;
            font-family: inherit;
            cursor: pointer;
            text-decoration: underline;
            text-underline-offset: 2px;
        }

        @keyframes spin { to { transform: rotate(360deg); } }
        @keyframes float {
            0%, 100% { transform: translate3d(0, 0, 0) rotate(0deg); }
            50% { transform: translate3d(0, -18px, 0) rotate(6deg); }
        }
        @keyframes pulse {
            0%, 100% { opacity: 0.55; transform: scale(0.96); }
            50% { opacity: 1; transform: scale(1.04); }
        }
        @keyframes boltPulse {
            0%, 100% { opacity: 0.75; transform: scale(0.94); }
            50% { opacity: 1; transform: scale(1.06); }
        }
        @keyframes stripes { to { background-position: 40px 0, 0 0; } }
        @keyframes slide {
            0% { margin-left: -45%; }
            100% { margin-left: 105%; }
        }
        @keyframes rise {
            from { opacity: 0; transform: translateY(18px) scale(0.985); }
            to { opacity: 1; transform: translateY(0) scale(1); }
        }

        @media (max-width: 520px) {
            .card { padding: 38px 24px 28px; border-radius: 22px; }
            .shape.s1, .shape.s3 { width: 100px; height: 100px; }
            .shape.s6 { display: none; }
            .bar-meta { font-size: 11px; }
        }

        @media (prefers-reduced-motion: reduce) {
            *, *::before, *::after {
                animation-duration: 0.001ms !important;
                animation-iteration-count: 1 !important;
                transition-duration: 0.001ms !important;
            }
        }
    </style>
</head>
<body>
    <div class="scene" aria-hidden="true">
        <span class="shape circle s1"></span>
        <span class="shape square s2"></span>
        <span class="shape circle s3"></span>
        <span class="shape square s4"></span>
        <span class="shape circle s5"></span>
        <span class="shape square s6"></span>
    </div>

    <main class="card" role="main">
        <div class="gear-wrap">
            <span class="gear-halo" aria-hidden="true"></span>
            <svg class="gear-svg" viewBox="0 0 120 120" aria-hidden="true">
                <defs>
                    <linearGradient id="gearGrad" x1="0" y1="0" x2="1" y2="1">
                        <stop offset="0%" stop-color="#8be9c0"/>
                        <stop offset="55%" stop-color="#9db7ff"/>
                        <stop offset="100%" stop-color="#ffd479"/>
                    </linearGradient>
                </defs>
                <g class="gear-spin" fill="url(#gearGrad)">
                    <circle cx="60" cy="60" r="33"/>
                    <rect x="53" y="7" width="14" height="24" rx="5"/>
                    <rect x="53" y="89" width="14" height="24" rx="5"/>
                    <rect x="7" y="53" width="24" height="14" rx="5"/>
                    <rect x="89" y="53" width="24" height="14" rx="5"/>
                    <rect x="53" y="7" width="14" height="24" rx="5" transform="rotate(45 60 60)"/>
                    <rect x="53" y="89" width="14" height="24" rx="5" transform="rotate(45 60 60)"/>
                    <rect x="7" y="53" width="24" height="14" rx="5" transform="rotate(45 60 60)"/>
                    <rect x="89" y="53" width="24" height="14" rx="5" transform="rotate(45 60 60)"/>
                </g>
                <circle cx="60" cy="60" r="16" fill="#0a1020"/>
                <circle cx="60" cy="60" r="16" fill="none" stroke="rgba(148,163,184,0.30)"/>
            </svg>
            <svg class="bolt" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true">
                <path d="M13 2 4 14h6l-1 8 9-12h-6l1-8z"/>
            </svg>
        </div>

        <span class="badge">{{ $badge }}</span>
        <h1>{{ $title }}</h1>
        <p class="message">{{ $message }}</p>

        <div class="bar {{ $progress === null ? 'indeterminate' : '' }}" role="progressbar"
             aria-valuemin="0" aria-valuemax="100"
             @if($progress !== null) aria-valuenow="{{ $progress }}" @endif>
            <span class="fill" style="width: {{ $progress === null ? 100 : $progress }}%"></span>
        </div>
        <div class="bar-meta">
            <span>{{ $progress === null ? 'Sedang diproses...' : $progress . '% selesai' }}</span>
            @if($eta !== '')
                <span>ETA: {{ $eta }}</span>
            @endif
        </div>

        <div class="brand">{{ $brand }}</div>
    </main>

    <button type="button" class="admin-btn" id="adminOpen" aria-haspopup="dialog">Admin</button>

    <div class="modal" id="adminModal" role="dialog" aria-modal="true" aria-hidden="true" aria-label="Login admin">
        <div class="modal-card">
            <button type="button" class="modal-close" id="adminClose" aria-label="Tutup">&times;</button>
            <h2>Login Admin</h2>
            <form id="adminForm" autocomplete="off">
                <div id="adminStep1">
                    <label class="field">
                        <span>Username</span>
                        <input type="text" name="user" autocomplete="username" required>
                    </label>
                    <label class="field">
                        <span>Password</span>
                        <input type="password" name="password" autocomplete="current-password" required>
                    </label>
                </div>
                <div id="adminStep2" style="display: none;">
                    <p class="step-hint" id="adminStepHint">Masukkan kode 2FA untuk akun ini.</p>
                    <label class="field" id="adminCodeWrap">
                        <span>Kode 2FA</span>
                        <input type="text" name="code" inputmode="numeric" autocomplete="one-time-code" maxlength="12">
                    </label>
                    <label class="field" id="adminRecoveryWrap" style="display: none;">
                        <span>Recovery Token</span>
                        <input type="text" name="recovery" autocomplete="off">
                    </label>
                    <button type="button" class="link-btn" id="adminRecoveryToggle">Pakai recovery token</button>
                </div>
                <p class="err" id="adminErr" role="alert"></p>
                <button type="submit" class="submit" id="adminSubmit">Masuk</button>
            </form>
        </div>
    </div>

    <script>
        (function () {
            var meta = document.querySelector('meta[name="csrf-token"]');
            var token = meta ? meta.getAttribute('content') : '';
            var modal = document.getElementById('adminModal');
            var form = document.getElementById('adminForm');
            var err = document.getElementById('adminErr');
            var openBtn = document.getElementById('adminOpen');
            var closeBtn = document.getElementById('adminClose');
            var step1 = document.getElementById('adminStep1');
            var step2 = document.getElementById('adminStep2');
            var stepHint = document.getElementById('adminStepHint');
            var codeWrap = document.getElementById('adminCodeWrap');
            var recoveryWrap = document.getElementById('adminRecoveryWrap');
            var recoveryToggle = document.getElementById('adminRecoveryToggle');
            var submitBtn = document.getElementById('adminSubmit');
            var pendingToken = null;
            var useRecovery = false;

            function resetSteps() {
                pendingToken = null;
                useRecovery = false;
                step1.style.display = '';
                step2.style.display = 'none';
                codeWrap.style.display = '';
                recoveryWrap.style.display = 'none';
                recoveryToggle.textContent = 'Pakai recovery token';
                stepHint.textContent = 'Masukkan kode 2FA untuk akun ini.';
                submitBtn.textContent = 'Masuk';
                form.code.value = '';
                form.recovery.value = '';
            }

            function open() {
                resetSteps();
                modal.classList.add('open');
                modal.setAttribute('aria-hidden', 'false');
                var input = form.querySelector('input[name="user"]');
                if (input) { input.focus(); }
            }

            function close() {
                modal.classList.remove('open');
                modal.setAttribute('aria-hidden', 'true');
                err.textContent = '';
                resetSteps();
            }

            openBtn.addEventListener('click', open);
            closeBtn.addEventListener('click', close);

            recoveryToggle.addEventListener('click', function () {
                useRecovery = !useRecovery;
                codeWrap.style.display = useRecovery ? 'none' : '';
                recoveryWrap.style.display = useRecovery ? '' : 'none';
                recoveryToggle.textContent = useRecovery ? 'Pakai kode 2FA' : 'Pakai recovery token';
                (useRecovery ? form.recovery : form.code).focus();
            });

            modal.addEventListener('click', function (event) {
                if (event.target === modal) { close(); }
            });

            document.addEventListener('keydown', function (event) {
                if (event.key === 'Escape') { close(); }
            });

            form.addEventListener('submit', function (event) {
                event.preventDefault();
                err.textContent = '';
                submitBtn.disabled = true;

                var url = pendingToken ? '/auth/login/checkpoint' : '/auth/login';
                var body = new FormData();
                body.append('maintenance_admin', '1');

                if (pendingToken) {
                    body.append('confirmation_token', pendingToken);
                    if (useRecovery) {
                        body.append('recovery_token', form.recovery.value.trim());
                    } else {
                        body.append('authentication_code', form.code.value.trim());
                    }
                } else {
                    body.append('user', form.user.value);
                    body.append('password', form.password.value);
                }

                fetch(url, {
                    method: 'POST',
                    credentials: 'same-origin',
                    headers: {
                        'X-CSRF-TOKEN': token,
                        'Accept': 'application/json',
                        'X-Requested-With': 'XMLHttpRequest'
                    },
                    body: body
                }).then(function (response) {
                    var type = response.headers.get('content-type') || '';
                    if (type.indexOf('application/json') === -1) {
                        window.location.href = '/';
                        return null;
                    }
                    return response.json().then(function (data) {
                        return { ok: response.ok, data: data };
                    });
                }).then(function (result) {
                    if (!result) { return; }

                    var payload = result.data || {};
                    var data = payload.data || payload;

                    if (result.ok && data && data.complete) {
                        window.location.href = '/';
                        return;
                    }

                    if (result.ok && data && data.complete === false && data.confirmation_token) {
                        pendingToken = data.confirmation_token;
                        useRecovery = false;
                        step1.style.display = 'none';
                        step2.style.display = '';
                        codeWrap.style.display = '';
                        recoveryWrap.style.display = 'none';
                        recoveryToggle.textContent = 'Pakai recovery token';
                        stepHint.textContent = 'Akun ini memakai 2FA. Masukkan kode dari aplikasi authenticator.';
                        submitBtn.textContent = 'Verifikasi';
                        form.code.value = '';
                        form.code.focus();
                        return;
                    }

                    var message = 'Login gagal.';
                    if (payload.errors) {
                        for (var key in payload.errors) {
                            if (payload.errors[key] && payload.errors[key].length) {
                                message = payload.errors[key][0];
                                break;
                            }
                        }
                    } else if (payload.error || payload.message) {
                        message = payload.error || payload.message;
                    }

                    if (payload.message && /expired|refresh/i.test(payload.message)) {
                        resetSteps();
                    }

                    err.textContent = message;
                }).catch(function () {
                    err.textContent = 'Tidak bisa menghubungi server.';
                }).finally(function () {
                    submitBtn.disabled = false;
                });
            });
        })();
    </script>
</body>
</html>
