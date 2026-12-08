# PRODUCT REQUIREMENTS DOCUMENT (PRD)

## TELKOM-IN-COMPETITION V2
### Screen 01 — My Competitions

**Platform:** Mobile Application  
**Framework:** Flutter  
**Programming Language:** Dart  
**Product Area:** My Competitions  
**Responsible Developer:** Ananta Puti  
**Document Status:** Draft — Screen Specification  
**Version:** 1.0

---

# 1. Project Overview

Telkom-In-Competition V2 merupakan pengembangan dari platform Telkom-In-Competition versi sebelumnya yang telah tersedia dalam bentuk website.

Pada V2, platform dikembangkan dengan menambahkan aplikasi mobile berbasis Flutter untuk memberikan kemudahan bagi mahasiswa dalam mengakses dan mengelola informasi kompetisi melalui perangkat smartphone.

Aplikasi mobile dan website dirancang sebagai satu ekosistem terintegrasi melalui REST API dan sumber data bersama.

Dalam pengembangan aplikasi mobile, terdapat empat navigasi utama, yaitu Home, Explore, My Competitions, dan Profile.

Bagian My Competitions menjadi tanggung jawab Ananta Puti. Fitur ini berfokus pada penyajian daftar kompetisi yang diikuti pengguna, pemantauan status partisipasi, serta pembaruan status kompetisi.

## 1.1 Existing Development

Berdasarkan kondisi repository saat ini, beberapa bagian awal aplikasi telah tersedia:

- Splash Screen.
- Onboarding.
- Setup awal proyek Flutter.

PRD ini tidak membahas pengembangan ulang Splash Screen dan Onboarding. Fokus spesifikasi dimulai dari fitur My Competitions.

---

# 2. Product Description

My Competitions merupakan halaman yang digunakan mahasiswa untuk melihat dan memantau kompetisi yang telah mereka ikuti.

Halaman ini menampilkan ringkasan jumlah kompetisi aktif, pengelompokan kompetisi berdasarkan status, serta daftar kompetisi dalam bentuk Competition Card.

Pengguna dapat memilih status kompetisi melalui tab yang tersedia, melihat informasi singkat kompetisi, dan mengakses aksi Update Status.

Halaman ini dirancang agar pengguna dapat memantau perjalanan partisipasi kompetisi secara lebih terstruktur.

---

# 3. Objectives

Tujuan pengembangan My Competitions adalah:

1. Menampilkan daftar kompetisi yang diikuti oleh pengguna.
2. Memudahkan pengguna memantau status partisipasi kompetisi.
3. Mengelompokkan kompetisi berdasarkan status yang tersedia.
4. Menampilkan informasi ringkas setiap kompetisi.
5. Menyediakan akses menuju informasi detail kompetisi.
6. Menyediakan aksi untuk memperbarui status kompetisi.
7. Mengintegrasikan data partisipasi pengguna dengan sistem.

---

# 4. Target User

## 4.1 Primary User

Mahasiswa Telkom University yang menggunakan Telkom-In-Competition untuk menemukan, mengikuti, dan memantau kompetisi.

## 4.2 User Needs

Pengguna membutuhkan:

- Daftar kompetisi yang telah diikuti.
- Informasi status setiap kompetisi.
- Informasi tanggal dan mode pelaksanaan kompetisi.
- Cara mudah berpindah antara kompetisi berdasarkan status.
- Akses untuk melihat detail kompetisi.
- Cara memperbarui status kompetisi jika diperlukan.

---

# 5. Scope of Development

## 5.1 In Scope

Pengembangan Screen 01 — My Competitions mencakup:

- Header halaman My Competitions.
- Ringkasan jumlah kompetisi aktif.
- Tab status kompetisi.
- Daftar kompetisi.
- Competition Card.
- Informasi singkat kompetisi.
- Aksi Update Status.
- Akses menuju detail kompetisi.
- Bottom Navigation.
- Loading, Empty, dan Error State.
- Integrasi data partisipasi pengguna.

## 5.2 Out of Scope

Fitur berikut tidak dibahas secara mendalam dalam dokumen ini:

- Home Dashboard.
- Explore Competition.
- Profile Management.
- Splash Screen.
- Onboarding.
- Detail implementasi Competition Detail.
- Detail implementasi Update Status.
- Detail backend dan database secara menyeluruh.

Spesifikasi untuk screen dan fitur tersebut akan dibuat pada dokumen atau bagian PRD berikutnya.

---

# 6. Screen Specification

## 6.1 Screen Name

My Competitions

## 6.2 Screen Purpose

Menampilkan kompetisi yang diikuti pengguna dan membantu pengguna memantau status partisipasi setiap kompetisi.

## 6.3 Screen Layout

Halaman My Competitions terdiri dari beberapa bagian utama:

1. Status Bar.
2. App Bar.
3. Active Competition Summary.
4. Competition Status Tabs.
5. Competition List.
6. Competition Card.
7. Bottom Navigation.

Layout mengikuti desain UI/UX yang telah disepakati dan design system Telkom-In-Competition.

---

# 7. UI Component Specification

## 7.1 Status Bar

Status bar menampilkan informasi sistem perangkat, seperti:

- Waktu.
- Koneksi jaringan.
- Status baterai.

Status bar mengikuti sistem operasi perangkat dan tidak memerlukan implementasi khusus pada halaman.

## 7.2 App Bar

App Bar menampilkan judul halaman:

**My Competitions**

Ketentuan:

- Judul berada di tengah secara horizontal.
- Menggunakan tipografi sesuai design system.
- Tidak menampilkan tombol kembali karena halaman merupakan bagian dari navigasi utama.
- Tampilan App Bar konsisten dengan halaman utama lainnya.

## 7.3 Active Competition Summary

Komponen ini menampilkan ringkasan jumlah kompetisi aktif yang diikuti pengguna.

### Komponen

- Ikon kompetisi.
- Jumlah kompetisi aktif.
- Teks pendukung.

### Contoh Tampilan

**3 active competitions**

Keep your competition journey on track.

### Behavior

- Jumlah kompetisi ditampilkan berdasarkan data partisipasi pengguna.
- Nilai jumlah kompetisi diperbarui ketika data partisipasi berubah.
- Ringkasan menggunakan tampilan kartu dengan warna primary sesuai design system.

Definisi status yang termasuk dalam kategori kompetisi aktif perlu disesuaikan dengan aturan status yang disepakati pada tahap implementasi.

## 7.4 Competition Status Tabs

Komponen ini digunakan untuk mengelompokkan kompetisi berdasarkan status partisipasi.

### Tab yang Tersedia

| Tab | Deskripsi |
|---|---|
| Planned | Kompetisi yang direncanakan untuk diikuti atau masih berada pada tahap perencanaan. |
| Preparing | Kompetisi yang sedang dipersiapkan oleh pengguna. |
| Registered | Kompetisi yang telah didaftarkan atau diikuti secara resmi. |
| Completed | Kompetisi yang telah selesai diikuti. |

### Tab Behavior

- Pengguna dapat memilih salah satu tab.
- Tab aktif ditandai dengan warna primary.
- Tab tidak aktif menggunakan warna secondary.
- Setiap tab menampilkan jumlah kompetisi pada status tersebut.
- Daftar kompetisi berubah sesuai tab yang dipilih.
- Perpindahan tab tidak mengarahkan pengguna ke halaman baru.
- Tab dapat digulir secara horizontal jika tidak seluruhnya muat pada layar.

### Active Tab Example

Planned (1) | Preparing (1) | Registered (1) | Completed

## 7.5 Competition List

Competition List menampilkan kompetisi yang sesuai dengan status yang sedang dipilih.

### Behavior

- Daftar ditampilkan secara vertikal.
- Pengguna dapat melakukan scrolling.
- Setiap kompetisi ditampilkan dalam Competition Card.
- Data yang ditampilkan harus sesuai dengan akun pengguna.
- Jika tidak ada kompetisi pada status tertentu, sistem menampilkan Empty State.

## 7.6 Competition Card

Competition Card merupakan komponen utama untuk menampilkan informasi ringkas kompetisi.

### Card Components

#### A. Competition Poster

Menampilkan poster atau thumbnail kompetisi.

Ketentuan:

- Menggunakan gambar kompetisi yang tersedia.
- Menjaga rasio dan ukuran gambar secara konsisten.
- Jika gambar tidak tersedia, tampilkan placeholder.
- Gambar tidak boleh merusak layout card.

#### B. Competition Status

Menampilkan status kompetisi, seperti:

- Planned.
- Preparing.
- Registered.
- Completed.

Status ditampilkan menggunakan label atau badge sesuai design system.

#### C. Competition Name

Menampilkan nama kompetisi.

Ketentuan:

- Menggunakan tipografi Body sesuai design system.
- Nama kompetisi dapat menggunakan maksimal dua baris.
- Teks panjang ditangani dengan text overflow.
- Nama kompetisi tetap dapat dibaca dengan jelas.

#### D. Competition Date

Menampilkan tanggal kompetisi atau tanggal relevan yang tersedia pada data kompetisi.

Format tanggal mengikuti format yang digunakan pada aplikasi.

#### E. Competition Mode

Menampilkan mode pelaksanaan kompetisi jika tersedia.

Contoh:

- Online.
- Offline.
- Hybrid.

#### F. Bookmark Button

Menampilkan status bookmark kompetisi.

Ketentuan:

- Menggunakan ikon bookmark.
- Status ikon mengikuti data bookmark pengguna.
- Interaksi bookmark mengikuti mekanisme yang digunakan pada aplikasi.

#### G. Update Status Action

Menampilkan aksi:

**Update Status**

Aksi ini digunakan untuk membuka alur pembaruan status kompetisi.

Detail perilaku tombol, pilihan status, dan konfirmasi perubahan akan dijelaskan pada PRD Screen Update Competition Status.

---

# 8. User Flow

## 8.1 Main Flow

1. Pengguna membuka aplikasi Telkom-In-Competition.
2. Pengguna masuk ke halaman My Competitions melalui Bottom Navigation.
3. Sistem mengambil data partisipasi pengguna.
4. Sistem menampilkan ringkasan jumlah kompetisi aktif.
5. Sistem menampilkan tab status kompetisi.
6. Pengguna memilih salah satu tab.
7. Sistem menampilkan daftar kompetisi berdasarkan status yang dipilih.
8. Pengguna memilih Competition Card untuk melihat detail kompetisi atau memilih Update Status untuk mengakses pembaruan status.

## 8.2 Status Filtering Flow

1. Pengguna berada pada halaman My Competitions.
2. Pengguna memilih tab Planned, Preparing, Registered, atau Completed.
3. Sistem membaca status yang dipilih.
4. Sistem menampilkan kompetisi dengan status yang sesuai.
5. Jika tidak terdapat data, sistem menampilkan Empty State.

---

# 9. Functional Requirements

## FR-01 — Load Participation Data

Sistem harus mengambil data kompetisi yang diikuti oleh pengguna yang sedang login.

Data yang ditampilkan harus sesuai dengan identitas pengguna.

## FR-02 — Display Active Competition Count

Sistem harus menampilkan jumlah kompetisi aktif berdasarkan data partisipasi pengguna.

## FR-03 — Display Competition Status Tabs

Sistem harus menampilkan tab Planned, Preparing, Registered, dan Completed.

## FR-04 — Filter Competition by Status

Sistem harus memungkinkan pengguna memilih tab status dan menampilkan daftar kompetisi yang sesuai.

## FR-05 — Display Competition Card

Sistem harus menampilkan informasi kompetisi dalam bentuk Competition Card.

## FR-06 — Navigate to Competition Detail

Pengguna dapat membuka halaman detail kompetisi melalui Competition Card.

## FR-07 — Access Update Status

Pengguna dapat mengakses fitur Update Status melalui Competition Card.

## FR-08 — Display Bookmark Status

Sistem harus menampilkan status bookmark kompetisi sesuai data pengguna.

## FR-09 — Bottom Navigation

Sistem harus menyediakan navigasi utama:

- Home.
- Explore.
- My Competitions.
- Profile.

Pada halaman My Competitions, navigasi ini harus ditampilkan sebagai navigasi aktif.

---

# 10. Data Requirements

Data berikut diperlukan untuk menampilkan halaman My Competitions.

| Data | Deskripsi |
|---|---|
| Participation ID | Identitas data partisipasi pengguna. |
| User ID | Identitas pengguna. |
| Competition ID | Identitas kompetisi. |
| Competition Name | Nama kompetisi. |
| Competition Poster | Poster atau thumbnail kompetisi. |
| Participation Status | Status partisipasi pengguna. |
| Competition Date | Tanggal kompetisi atau tanggal relevan. |
| Competition Mode | Mode pelaksanaan kompetisi. |
| Bookmark Status | Status bookmark kompetisi. |

Daftar tersebut merupakan kebutuhan data untuk tampilan. Struktur database, nama field, dan format respons API akan disesuaikan dengan implementasi backend yang digunakan.

---

# 11. UI/UX Design Guidelines

Seluruh implementasi harus mengikuti design system Telkom-In-Competition.

## 11.1 Brand Identity

- Menggunakan identitas visual Telkom-In-Competition.
- Logo tidak boleh diubah proporsi maupun warnanya.
- Warna utama mengikuti design system.
- Tidak membuat gaya visual baru yang berbeda dari desain yang telah disepakati.

## 11.2 Color

Gunakan token warna yang tersedia pada design system:

- Primary.
- Dark Text.
- Secondary.
- Background.
- Border.
- Success.
- Warning.
- Error.

Warna untuk status kompetisi harus konsisten dengan desain yang telah dibuat.

## 11.3 Typography

Gunakan ukuran tipografi sesuai design system:

| Typography | Ukuran |
|---|---:|
| Subtitle | 16 |
| Body | 14 |
| Caption / Label | 12 |
| Button Label | 14 |

## 11.4 Spacing

Gunakan skala spacing:

4, 8, 12, 16, 24, dan 32.

Spacing diterapkan secara konsisten pada:

- Jarak antarkomponen.
- Padding Competition Card.
- Jarak antarstatus tab.
- Margin halaman.
- Jarak teks dan ikon.

## 11.5 Components

Komponen yang digunakan harus konsisten dengan design system:

- Competition Card.
- Button.
- Status Label.
- Bottom Navigation.
- Loading Indicator.
- Empty State.
- Error State.

## 11.6 Responsive Layout

- Layout menyesuaikan ukuran layar perangkat.
- Competition Card tetap dapat dibaca pada ukuran layar yang berbeda.
- Tab status dapat digulir secara horizontal.
- Bottom Navigation tetap berada di bagian bawah layar.
- Konten tidak boleh terpotong atau keluar dari area layar.

---

# 12. UI States

## 12.1 Loading State

Ketika data kompetisi sedang dimuat:

- Tampilkan indikator loading.
- Hindari menampilkan daftar kosong sebelum proses pemuatan selesai.
- Pertahankan struktur halaman utama.
- Hindari interaksi yang dapat menyebabkan permintaan data berulang secara tidak perlu.

## 12.2 Empty State

Jika pengguna belum memiliki kompetisi pada status yang dipilih:

Tampilkan pesan:

**No competitions yet.**

Explore competitions to start your journey.

Pengguna dapat diarahkan menuju halaman Explore melalui navigasi utama.

## 12.3 Error State

Jika data gagal dimuat:

- Tampilkan pesan kesalahan yang mudah dipahami.
- Sediakan aksi untuk mencoba kembali.
- Pertahankan struktur halaman.
- Jangan menampilkan data yang tidak sesuai dengan pengguna.

Contoh pesan:

**Unable to load competitions.**

Please try again.

## 12.4 Success State

Jika data berhasil dimuat:

- Tampilkan jumlah kompetisi aktif.
- Tampilkan tab status.
- Tampilkan daftar kompetisi sesuai status.
- Pastikan informasi pada card sesuai dengan data yang diterima.

---

# 13. Acceptance Criteria

Screen My Competitions dinyatakan memenuhi kebutuhan apabila:

1. Pengguna dapat membuka My Competitions melalui Bottom Navigation.
2. Sistem menampilkan jumlah kompetisi aktif.
3. Sistem menampilkan empat tab status.
4. Pengguna dapat memilih tab status.
5. Daftar kompetisi berubah sesuai status yang dipilih.
6. Competition Card menampilkan informasi kompetisi yang tersedia.
7. Pengguna dapat membuka detail kompetisi.
8. Pengguna dapat mengakses aksi Update Status.
9. Status bookmark ditampilkan sesuai data pengguna.
10. My Competitions ditandai sebagai navigasi aktif.
11. Tampilan konsisten dengan design system.
12. Loading State ditampilkan ketika data sedang dimuat.
13. Empty State ditampilkan ketika tidak ada kompetisi.
14. Error State ditampilkan ketika data gagal dimuat.
15. Layout dapat menyesuaikan ukuran layar perangkat.

---

# 14. Implementation Notes

PRD ini menjadi acuan untuk pengembangan Screen 01 — My Competitions.

Implementasi dilakukan dengan memperhatikan:

- Struktur proyek Flutter yang sudah tersedia.
- Konsistensi dengan Splash Screen dan Onboarding yang telah ada.
- Penggunaan komponen UI yang dapat digunakan kembali.
- Pemisahan tampilan dan logika aplikasi.
- Konsistensi design system.
- Kesesuaian data dengan kebutuhan backend.
- Penggunaan data aktual ketika API tersedia.

Jika integrasi API belum tersedia, data sementara dapat digunakan untuk pengembangan UI. Data sementara harus dibedakan dari data aktual dan tidak dianggap sebagai implementasi integrasi yang telah selesai.

---

# 15. Open Questions

Beberapa aturan produk perlu dikonfirmasi sebelum implementasi final:

1. Apakah Planned, Preparing, Registered, dan Completed merupakan status yang dapat diubah langsung oleh pengguna?
2. Apakah status Registered diperbarui otomatis setelah pengguna berhasil mendaftar kompetisi?
3. Apakah pengguna dapat mengubah status menjadi Completed secara manual?
4. Apakah ikon bookmark dapat diubah langsung dari halaman My Competitions?
5. Status mana saja yang dihitung sebagai Active Competitions?
6. Tanggal yang ditampilkan pada Competition Card merupakan tanggal pelaksanaan kompetisi atau deadline pendaftaran?
7. Apakah Update Status membuka dialog, bottom sheet, atau halaman baru?

Pertanyaan tersebut perlu dikonfirmasi agar implementasi sesuai dengan kebutuhan produk dan desain UI/UX yang telah disepakati.

---

# 16. Conclusion

My Competitions merupakan salah satu navigasi utama pada aplikasi mobile Telkom-In-Competition V2.

Halaman ini berfokus pada penyajian daftar kompetisi yang diikuti mahasiswa, pemantauan status partisipasi, serta akses menuju detail dan pembaruan status kompetisi.

Pengembangan dilakukan dengan mempertahankan desain UI/UX yang telah disepakati dan mengikuti design system Telkom-In-Competition.

PRD ini hanya mencakup Screen 01 — My Competitions. Spesifikasi Competition Detail dan Update Competition Status akan disusun secara terpisah pada tahap berikutnya.