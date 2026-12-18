# Ritme • Fokus & Pomodoro Timer

UAS Mobile Programming • Rizal Suryawan • 241011750067 • 04SIFE002
Universitas Pamulang, S-1 Sistem Informasi • Semester IV • 2026/2027

Nama proyek Flutter `uas_rizal`. ID Android `com.rizalsuryawan.ritme`.
Lima menu utama meliputi Fokus, Riwayat (termasuk statistik), Tugas, Profil dan Setelan.

## Menjalankan

1. Gunakan Flutter 3.47.7 atau SDK yang kompatibel dengan pubspec.lock, Android SDK 37 dan JDK yang kompatibel dengan Gradle 9.3.1.
2. Jalankan `flutter pub get` dan `flutter test`. Gunakan `flutter run` untuk demo lokal.
3. Untuk akun daring, terapkan `docs/supabase_schema.sql` pada proyek Supabase yang sesuai. Aktifkan email dan tambahkan redirect `com.rizalsuryawan.uasrizal://auth-callback` sesuai AppConstants. Gunakan URL proyek dan kunci klien publishable/anon. Jangan gunakan service_role.
4. Pastikan konfigurasi Firebase Android cocok dengan ID Android. Uji pesan melalui Firebase Console pada perangkat yang memberi izin notifikasi.
5. Simpan konfigurasi klien di luar repositori dalam JSON dengan nama kunci SUPABASE_URL dan SUPABASE_ANON_KEY.

```sh
flutter run --dart-define-from-file=../ritme.json
flutter build apk --release --dart-define-from-file=../ritme.json
```

Untuk tanda tangan rilis, android/key.properties memuat storeFile (relatif terhadap android/app), storePassword, keyAlias, dan keyPassword. Tanpa konfigurasi ini Gradle memakai sertifikat debug. Jangan sertakan keystore dan password pada arsip. Hasil build ada di build/app/outputs/flutter-apk/app-release.apk.

## Alur aplikasi

Layar mengamati ViewModel melalui Provider. Drift menyimpan sesi, tugas, antrean hapus dan foto per akun. Sinkronisasi mencoba mengirim perubahan saat data berubah, setelah login dan ketika aplikasi kembali aktif. Akun demo memakai penyimpanan lokal. Foto cloud berada di bucket privat ritme-avatars, maksimal 2 MB (JPEG/PNG).

Dokumentasi ada di docs/LAPORAN_UAS_RIZAL.md. Ambil ulang layar contoh dengan `flutter test test/capture_screens.dart` pada lingkungan Flutter dengan variabel FLUTTER_ROOT.
