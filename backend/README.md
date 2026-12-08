# Telkom In Competition — Backend (Hybrid Rust + PostgREST)

Backend hybrid untuk aplikasi **Telkom In Competition** menggunakan:
- **PostgreSQL 16** — penyimpanan data + Row Level Security (RLS) ketat.
- **PostgREST v12** (`/rest/*`) — REST API otomatis untuk CRUD tabel `public.*`.
- **Rust (`axum` + `sqlx` + `argon2` + `jsonwebtoken`)** (`/auth/*`) — autentikasi, hashing Argon2id, penerbitan HS256 JWT untuk PostgREST, rotasi & revokasi refresh token, serta password reset.
- **Caddy 2** — reverse proxy satu pintu (lokal `:8080`, produksi HTTPS otomatis).

## Menjalankan Secara Lokal

1. Salin template environment dan isi password/secret acak:
   ```powershell
   Copy-Item .env.example .env
   ```
   Pastikan `JWT_SECRET` minimal 32 karakter acak.

2. Jalankan seluruh stack dengan Docker Compose:
   ```powershell
   docker compose up -d --build
   ```

3. Cek status container & health endpoint:
   ```powershell
   docker compose ps
   curl http://127.0.0.1:8080/auth/health
   curl http://127.0.0.1:8080/rest/competitions
   ```

> **Untuk Android Emulator**: gunakan base URL `http://10.0.2.2:8080` agar emulator dapat mengakses `localhost:8080` di komputer host.

## Endpoint Utama

### Auth (`rust-auth` via `/auth/*`)
| Method | Path | Keterangan |
|---|---|---|
| `GET` | `/auth/health` | Healthcheck |
| `POST` | `/auth/register` | `{ email, password, full_name }` → buat user, profil, preferensi & notifikasi sambutan |
| `POST` | `/auth/login` | `{ email, password, remember_me }` → `refresh_token` hanya diterbitkan jika `remember_me: true` |
| `POST` | `/auth/refresh` | `{ refresh_token }` → rotasi refresh token & access token baru |
| `POST` | `/auth/logout` | `{ refresh_token? }` + Bearer → revokasi refresh token di server |
| `GET` | `/auth/me` | Bearer JWT → info akun aktif |
| `POST` | `/auth/forgot-password` | `{ email }` → terbitkan token reset password (respons generik anti-enumerasi) |
| `POST` | `/auth/reset-password` | `{ token, new_password }` → ganti password & revokasi semua refresh token |

### CRUD (`PostgREST` via `/rest/*`)
- `GET /rest/competitions` (publik/authenticated)
- `GET/PATCH /rest/profiles` (milik sendiri; `user_id` & `email` tidak dapat diubah)
- `GET/POST/PATCH/DELETE /rest/participations` (milik sendiri)
- `GET/POST/PATCH/DELETE /rest/deadline_reminders` (milik sendiri)
- `GET /rest/notifications` & `PATCH /rest/notifications?id=eq.<id>` (hanya kolom `is_read`; `INSERT` klien ditolak `403`)
- `GET/POST/PATCH /rest/notification_preferences` (milik sendiri)

## Checklist Deploy ke VPS (Produksi)
1. Set DNS domain (mis. `api.domainanda.com`) ke IP VPS dan buka port `80` & `443`.
2. Di `.env` produksi, ubah `CADDY_SITE_ADDRESS=api.domainanda.com`, set `CORS_ALLOWED_ORIGIN` ke origin web produksi, dan gunakan secret baru yang kuat.
3. Di `docker-compose.yml` produksi, pastikan port Caddy mengekspos `80:80` dan `443:443` agar Caddy otomatis menerbitkan sertifikat TLS Let's Encrypt.
4. Jangan pernah meng-commit `.env`.
