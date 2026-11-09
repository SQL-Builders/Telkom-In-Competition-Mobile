# Telkom In Competition — Mobile

Aplikasi mobile Flutter untuk peserta Telkom In Competition: menjelajahi kompetisi,
membaca detail lomba, dan memantau status partisipasi sendiri.

Aplikasi masih dalam tahap pengembangan UI. Fitur **My Competitions** sudah berjalan
penuh dengan **data mock in-memory**; autentikasi dan integrasi backend (Supabase) belum
diimplementasikan.

## Fitur

- **Splash Screen & Onboarding** — splash logo 4,5 detik, lanjut 3 halaman perkenalan.
- **My Competitions** (fitur utama) — daftar partisipasi dengan filter status
  (Planned/Preparing/Registered/Completed), bookmark, halaman detail kompetisi, dan
  update status.
- **Home, Explore, Profile** — masih placeholder.

## Tech Stack

- **Flutter 3.47.7 & Dart 3.13.5** — framework aplikasi (Material 3).
- **flutter_riverpod** — state management.
- **go_router** — routing & navigasi (bottom navigation 4 tab).
- **supabase_flutter** — backend yang direncanakan (baru diinisialisasi, belum ada query/auth).
- **flutter_dotenv** — konfigurasi `.env`.
- **flutter_lints** — linting.

## Menjalankan

```bash
cp .env.example .env   # isi SUPABASE_URL + SUPABASE_PUBLISHABLE_KEY (cukup publishable/anon key)
flutter pub get
flutter run --dart-define-from-file=.env
```

Di WSL/Linux bisa juga memakai `bash run_web.sh`, lalu buka http://localhost:8080.

> 🔒 File `.env` disuntikkan saat kompilasi (`--dart-define-from-file=.env`) dan tidak dibundel sebagai asset publik. Tetap gunakan publishable/anon key dan jangan pernah menaruh secret/service_role key di dalamnya.

## Struktur Folder

```text
lib/
├── app/          # root widget, router, shell navigasi, dan tema
├── core/         # konfigurasi Supabase dan notifikasi lokal (core/notifications)
├── shared/       # widget bersama lintas fitur (ikon, text field, judul/subjudul)
└── features/     # splash, onboarding, auth, home, explore, my_competitions, profile
```

Fitur `my_competitions` memakai lapisan lengkap `data/` (repository + mock), `domain/`
(model), dan `presentation/` (`screen/`, `widgets/`, `providers/`, `utils/`); fitur lain
baru memiliki `presentation/screen/`.

Halaman `auth` masih berupa file kosong dan belum direferensikan oleh route mana pun.
