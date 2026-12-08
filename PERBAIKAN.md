# Catatan Perbaikan TugasKu

## Cara menjalankan setelah perbaikan
File `AndroidManifest.xml` berubah, jadi **wajib build ulang penuh** (hot reload tidak cukup):

```
flutter clean
flutter pub get
flutter run            # atau: flutter build apk --release
```
Tidak ada dependensi baru. Setelah aplikasi terpasang, buka **Profil -> Atur waktu pengingat -> Kirim notifikasi uji**.

## 1. Jadwal kuliah tidak bisa dihapus
- Dulu satu-satunya cara hanya menggeser kartu (tidak ada petunjuk). Sekarang ada menu **⋮ -> Hapus** di tiap kartu, tombol **hapus** di form ubah, serta geser kartu (dengan konfirmasi).
- Menu **⋮ di pojok atas -> Hapus semua jadwal** (berguna bila hasil impor foto salah).
- Bug penyebab: penghapusan `async` sehingga item masih ada di layar saat `Dismissible` selesai, yang memicu error Flutter. Daftar kini diperbarui lebih dulu, baru database. Berlaku juga untuk daftar tugas.

## 2. Notifikasi (saklar on/off + pengaturan waktu)
- **Profil**: saklar **Notifikasi** (hidup/mati semua) dan menu **Atur waktu pengingat**.
- **Atur waktu pengingat** (layar baru):
  - Tugas/kuis/ujian: tepat waktu, 30 menit, 1/3/6/12 jam, 1/2/3 hari, atau 1 minggu sebelum.
  - Jadwal kuliah: tepat waktu, 5/10/15/30/45/60 menit sebelum.
  - Ringkasan harian: pilih jam sendiri.
  - Status izin, jumlah pengingat terjadwal, dan tombol **Kirim notifikasi uji**.
- Tombol lonceng per mata kuliah dan per tugas untuk menyalakan/mematikan pengingat satu item.
- **Penyebab notifikasi tidak pernah muncul**: `AndroidManifest.xml` tidak berisi izin dan *receiver* plugin notifikasi (`POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, `SCHEDULE_EXACT_ALARM`, `ScheduledNotificationReceiver`, dll.), dan `proguard-rules.pro` belum punya aturan untuk build release. Keduanya sudah ditambahkan.
- Pengingat memakai alarm tepat waktu bila diizinkan, selain itu alarm biasa. Isi notifikasi memakai tanggal absolut (bukan "Besok" yang basi saat bunyi).
- Zona waktu mengikuti perangkat (WIB/WITA/WIT).

## 3. OCR / pindai jadwal
- Teks hasil OCR sekarang digabung **per baris tabel** (hari, jam, nama, ruang yang sejajar jadi satu baris). Sebelumnya tiap sel terbaca terpisah sehingga data tercecer.
- Parser lebih pintar: kode MK, SKS, kelas, dan dosen dipisah dari nama; salah baca `O`/`l` pada jam (`10.OO`) dibetulkan; format `08.00-10.30`, `08:00 s/d 10:30`, `0800-1030`; hari sebagai judul; nama/ruang di baris terpisah.
- Dua cara baca dicoba, hasil terbaik dipakai.
- Hasil yang jamnya/harinya tidak terbaca **tidak lagi dicentang otomatis** dengan jam palsu 08:00; ditandai kuning dan baru tersimpan setelah Anda perbaiki.
- Tombol **Tempel teks jadwal** sebagai cadangan bila OCR gagal / di platform tanpa ML Kit.
- Pesan error lebih jelas; tidak crash di web/desktop.

## 4. Salah input jadwal
- Setelah menyimpan, layar Jadwal **otomatis pindah ke hari** mata kuliah yang baru (dulu tetap di hari ini sehingga data baru seolah tidak masuk).
- Peringatan bila jam **bentrok** dengan mata kuliah lain.
- Impor foto melewati mata kuliah yang sudah ada (tidak dobel).

## 5. Lain-lain
- `test/widget_test.dart` merujuk `MyApp` yang tidak ada (test gagal); diganti test yang sesuai.
- Folder duplikat `lib/lib/` dihapus.
- Label aplikasi `tugasku` -> `TugasKu`.
- Test parser diperbarui dan diperluas (`test/schedule_parser_test.dart`).

## Catatan
- Folder `android_old/` adalah sisa lama dan tidak dipakai; aman dihapus.
- Pada ponsel Xiaomi/Oppo/Vivo/Samsung, atur baterai TugasKu ke "Tanpa batasan" agar pengingat tetap muncul saat aplikasi ditutup.
