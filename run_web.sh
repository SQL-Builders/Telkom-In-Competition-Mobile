#!/usr/bin/env bash
set -euo pipefail

# Selalu berjalan dari direktori script ini berada, sehingga bisa
# dipanggil dari mana saja (mis. `bash ~/Telkom-In-Competition-Mobile/run_web.sh`).
cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")"

# Flutter SDK Linux milik tim diinstal di ~/flutter — tambahkan ke PATH
# bila ada, supaya script tidak bergantung pada konfigurasi shell pengguna.
if [ -x "$HOME/flutter/bin/flutter" ]; then
  export PATH="$HOME/flutter/bin:$PATH"
fi

if ! command -v flutter >/dev/null 2>&1; then
  echo "ERROR: Flutter SDK tidak ditemukan di PATH." >&2
  echo "  - WSL/Linux: SDK tim diinstal di ~/flutter (pastikan instalasi selesai)," >&2
  echo "    atau install Flutter sendiri lalu pastikan 'flutter' ada di PATH." >&2
  echo "  - Windows: jalankan 'flutter run' dari sisi Windows menggunakan" >&2
  echo "    Flutter SDK 3.47.x milik Anda (mis. lewat Android Studio / terminal Windows)." >&2
  exit 1
fi

if [ ! -f .env ]; then
  echo "ERROR: file .env tidak ditemukan — aplikasi tidak bisa di-build" >&2
  echo "  (pubspec.yaml mendeklarasikan .env sebagai asset wajib)." >&2
  echo "  Salin template:  cp .env.example .env  lalu isi kredensial Supabase Anda." >&2
  exit 1
fi

HOST="${WEB_HOST:-127.0.0.1}"   # default: hanya dari lokal (WSL2 tetap meneruskan localhost)
PORT="${WEB_PORT:-8080}"

# Validasi port (harus 1-5 digit angka)
if ! [[ "$PORT" =~ ^[0-9]{1,5}$ ]]; then
  echo "ERROR: WEB_PORT tidak valid: '$PORT' (harus 1-5 digit angka, mis. 8080)" >&2
  exit 1
fi

echo "==> Mengambil dependency (flutter pub get)..."
flutter pub get

echo ""
echo "==> Menjalankan aplikasi Flutter Web..."
echo "    Buka di browser: http://localhost:${PORT}"
echo "    (dari browser Windows juga bisa — WSL2 meneruskan localhost)"
if [ "$HOST" = "0.0.0.0" ]; then
  echo "    (WEB_HOST=0.0.0.0 → server juga dapat diakses dari LAN/HP — pastikan hanya untuk dev)"
fi
echo ""
echo "    Hot restart : tekan 'r'"
echo "    Full restart: tekan 'R'"
echo "    Keluar      : tekan 'q'"
echo ""

exec flutter run -d web-server --web-hostname="${HOST}" --web-port="${PORT}"
