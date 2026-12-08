# Telkom In Competition — Monorepo (Frontend + Backend)

Monorepo aplikasi **Telkom In Competition** yang terdiri dari:
- [`frontend/`](frontend/) — Aplikasi mobile & web Flutter (Riverpod, GoRouter, `http`, `flutter_secure_storage`, `flutter_local_notifications`).
- [`backend/`](backend/) — Backend hybrid **Rust (Axum + SQLx + Argon2id + JWT)** + **PostgREST v12** + **PostgreSQL 16 (RLS)** + **Caddy 2** dalam Docker Compose.

## Struktur Folder
```text
.
├── frontend/    # Aplikasi Flutter (lib/, android/, web/, test/, pubspec.yaml)
├── backend/     # Docker Compose, Caddyfile, db/init/ (SQL + RLS), auth-service/ (Rust)
└── .vscode/     # Konfigurasi launch & settings VS Code (mengarah ke frontend/)
```

## Menjalankan Backend (Lokal via Docker)
```powershell
cd backend
Copy-Item .env.example .env   # isi password & JWT_SECRET (>= 32 karakter)
docker compose up -d --build
```
Endpoint lokal tersedia di `http://127.0.0.1:8080` (`/auth/*` → Rust, `/rest/*` → PostgREST). Detail lengkap ada di [`backend/README.md`](backend/README.md).

## Menjalankan Frontend (Flutter)
```powershell
cd frontend
Copy-Item .env.example .env   # default Android Emulator: API_BASE_URL=http://10.0.2.2:8080
flutter pub get
flutter run --dart-define-from-file=.env
```
Dari VS Code, langsung tekan **F5** menggunakan konfigurasi *Telkom In Competition (Debug)* di `.vscode/launch.json`.
