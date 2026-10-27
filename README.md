# Telkom In Competition — Mobile (app)

Aplikasi Flutter untuk **Telkom In Competition — Mobile**.

## Prasyarat

- **Flutter SDK Linux 3.47.7**
  - WSL: sudah disiapkan tim di `~/flutter` — tidak perlu install sendiri.
  - Windows: gunakan Flutter 3.47.x milik Anda (untuk target Android/desktop).
- **File `.env`** — salin dari template lalu isi kredensial Supabase asli (isi **URL + publishable/anon key** — JANGAN service_role/secret key — file `.env` ter-bundle ke asset web publik):

  ```bash
  cp .env.example .env
  ```

## Cara Menjalankan (WSL/Linux)

```bash
bash run_web.sh
```

Script akan menjalankan `flutter pub get` lalu serve aplikasi, buka
**http://localhost:8080** di browser. Dari browser Windows juga bisa —
WSL2 otomatis meneruskan `localhost`.

- Ganti port: `WEB_PORT=3000 bash run_web.sh`
- Akses dari HP/LAN (dev only): `WEB_HOST=0.0.0.0 bash run_web.sh`

Saat aplikasi sudah berjalan: `r` = hot restart (web tidak mendukung
stateful hot reload), `R` = restart, `q` = quit.

## Alternatif: Release Build

```bash
flutter build web --release
cd build/web && python3 -m http.server 8080
```

## Android

Project ini sudah punya scaffold `android/`. Jalankan dari sisi Windows
dengan Android Studio atau `flutter run` menggunakan Flutter SDK dan
Android SDK milik Anda — tidak bisa dijalankan dari WSL tanpa Android SDK.

## Struktur Project

```
lib/
├── app/        # entry app & routing
├── core/       # konfigurasi inti (termasuk core/config/supabase_config.dart)
└── features/   # fitur aplikasi (auth, explore, home, dll.)
```

> **Catatan `.env`:** file ini ikut ter-bundle sebagai asset saat build web,
> sehingga hanya boleh berisi kredensial publik (URL project + publishable/anon
> key). Jangan pernah menaruh secret rahasia di dalamnya.
