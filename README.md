# TugasKu

**TugasKu** adalah aplikasi Flutter untuk membantu mahasiswa mengelola tugas, kuis, ujian (UTS/UAS), serta jadwal kuliah dalam satu tempat dengan penyimpanan lokal (offline-first).

## Fitur Utama

- **Autentikasi Lokal**: Halaman pembuka (*splash screen*), masuk (*login*), dan daftar akun (*register*) yang tersimpan secara lokal.
- **Beranda (Dashboard)**: Ringkasan progres tugas hari ini beserta persentase penyelesaian, daftar *deadline* terdekat, dan jadwal kuliah hari ini.
- **Manajemen Tugas**: Tambah, ubah, hapus, tandai selesai, pencarian, filter (`Semua`, `Aktif`, `Selesai`), dan pengingat per tugas.
- **Jadwal Kuliah & Impor OCR**: Kelola jadwal kuliah harian, pengecekan bentrok jam, serta impor jadwal otomatis dari foto menggunakan Google ML Kit Text Recognition maupun tempel teks jadwal.
- **Kalender Akademik**: Tampilan kalender bulanan dengan penanda agenda (tugas, kuis, UTS, dan UAS) beserta daftar agenda per tanggal yang dipilih.
- **Statistik, Profil & Pengingat**: Ringkasan jumlah tugas selesai, aktif, dan ujian, grafik penyelesaian tugas mingguan, saklar Mode Gelap, serta pengaturan notifikasi lokal (waktu pengingat tugas, kuliah, ringkasan harian, dan uji notifikasi).

## Teknologi & Paket Utama

- **Framework**: Flutter (Dart SDK `>=3.3.0 <4.0.0`)
- **State Management & Navigasi**: `provider`, `go_router`
- **Penyimpanan Lokal**: `sqflite`, `sqflite_common_ffi`, `sqflite_common_ffi_web`, `sqlite3_flutter_libs`, `shared_preferences`
- **UI & Kalender**: `table_calendar`, `fl_chart`, `intl`
- **OCR & Gambar**: `image_picker`, `google_mlkit_text_recognition`
- **Notifikasi Lokal**: `flutter_local_notifications`, `timezone`

## Struktur Direktori (`lib/`)

```text
lib/
├── core/
│   ├── constants/   # Konstanta aplikasi, channel notifikasi, dan zona waktu
│   ├── router/      # Konfigurasi GoRouter & transisi halaman
│   ├── theme/       # Tema terang/gelap dan palet warna utama
│   └── utils/       # Helper tanggal, validator form, dan parser jadwal/OCR
├── data/
│   ├── models/      # Model data (User, Course, Task, NotificationSettings)
│   ├── repositories/# Akses data autentikasi, mata kuliah, dan tugas
│   └── sources/     # Inisialisasi SQLite (mobile, desktop FFI, web)
├── providers/       # AuthProvider, TaskProvider, ScheduleProvider, CalendarProvider, SettingsProvider
├── screens/         # Halaman Splash, Auth, Home, Tasks, Schedule, Calendar, Profile & Widgets
└── services/        # Layanan notifikasi terjadwal & OCR
```

## Cara Menjalankan

1. Pastikan Flutter SDK sudah terpasang, lalu ambil seluruh dependensi:
   ```bash
   flutter pub get
   ```
2. Jalankan aplikasi di emulator atau perangkat:
   ```bash
   flutter run
   ```
   Untuk build rilis Android:
   ```bash
   flutter build apk --release
   ```

> **Catatan**: Zona waktu default notifikasi dapat disesuaikan pada `lib/core/constants/app_constants.dart` (`Asia/Jakarta`, `Asia/Makassar`, `Asia/Jayapura`). Detail catatan perbaikan teknis dapat dilihat di [PERBAIKAN.md](PERBAIKAN.md).

## Pengujian & Analisis

```bash
flutter analyze
flutter test
```
