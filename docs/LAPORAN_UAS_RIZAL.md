# LAPORAN UJIAN AKHIR SEMESTER — MOBILE PROGRAMMING

## Aplikasi "Uas Rizal Pomodoro"

| | |
|---|---|
| **Nama** | Rizal Suryawan |
| **NIM** | 241011750067 |
| **Program Studi** | Sistem Informasi S-1, Universitas Pamulang |
| **Mata Kuliah** | Mobile Programming (2 SKS, Semester IV) |
| **Dosen Pengampu** | Samso Supriyatna, S.Kom., M.Kom |
| **Tema** | Aplikasi Pomodoro (Fokus & Manajemen Waktu) — sudah diusulkan dan disetujui dosen |
| **Nama project** | `uas_rizal` (applicationId `com.rizalsuryawan.uas_rizal`) |

---

## 1. Latar Belakang & Tujuan

Aplikasi Pomodoro membantu mahasiswa mengatur waktu belajar dengan teknik Pomodoro: fokus intensif 25 menit, diselingi istirahat pendek 5 menit, dan istirahat panjang 15 menit setelah empat sesi fokus. Aplikasi ini dibangun sebagai pemenuhan tugas UAS Mobile Programming dengan arsitektur MVVM, integrasi API, dan animasi modern.

## 2. Rancangan / Mockup

Konsep visual: **premium dark-first** — latar gelap elegan, ring progress besar dengan aksen warna per mode (merah untuk Fokus, hijau untuk Istirahat Pendek, biru untuk Istirahat Panjang), tipografi besar, dan tombol kontrol melingkar. Struktur layar:

1. **Login / Register** — form email & kata sandi, tombol masuk, lanjut tamu demo.
2. **Fokus (Timer)** — segmented mode, ring progress, teks waktu mm:ss, estimasi selesai, session dots, tombol Reset/Play-Pause/Skip.
3. **Riwayat** — ListView sesi selesai (mode, durasi, tanggal, lokasi GPS, status sinkron), swipe/hapus dengan dialog konfirmasi + SnackBar undo, ketuk untuk detail.
4. **Statistik** — fokus hari ini, total sesi, total waktu, grafik batang 7 hari terakhir.
5. **Tugas** — CRUD penuh: tambah (dialog form), edit, centang selesai, tambah progres sesi, hapus (dialog konfirmasi), badge jumlah tugas aktif.
6. **Profil** — identitas pemilik, info mata kuliah/dosen, mode akun, token FCM + salin, logout (dialog konfirmasi).
7. **Pengaturan** — slider durasi fokus/istirahat, interval istirahat panjang, toggle auto-start, bunyi, getar, catat lokasi GPS.

Screenshot setiap layar terdapat pada folder `docs/screenshots/` (01_login … menu_setelan) dan dilampirkan pada ZIP pengumpulan.

## 3. Arsitektur MVVM & Penjelasan Alur Kode

Struktur folder `lib/` dipetakan 1-ke-1 dengan istilah MVVM agar mudah ditelusuri:

```
lib/
├── main.dart                  # composition root
├── core/                      # theme (Material 3 dark) & constants identitas
├── models/                    # PomodoroSession, TaskItem, TimerSettings, TimerMode
├── services/                  # TimerService, NotificationService, FcmService, LocationService, AudioService
├── repositories/              # SessionRepository (interface), LocalSessionRepository (Drift),
│                              #   SupabaseSyncService, SettingsRepository (SharedPreferences)
├── viewmodels/                # TimerViewModel, AuthViewModel, HistoryViewModel, TaskViewModel, SettingsViewModel
├── views/                     # Login, Register, Home (shell 6 menu), Timer, History, Statistics, Tasks, Profile, Settings
└── widgets/                   # ProgressRing (CustomPainter), ControlButtons, SessionDots, SessionTile
```

**Tahapan jalannya program:**

1. **`main()`** — `WidgetsFlutterBinding.ensureInitialized()`, format tanggal locale `id_ID`, muat `SharedPreferences`. Supabase diinisialisasi bila `SUPABASE_URL` & `SUPABASE_ANON_KEY` diberikan lewat `--dart-define`; Firebase dicoba diinisialisasi dan kegagalannya ditangkap (tanpa `google-services.json`, FCM nonaktif, aplikasi tetap jalan). Database Drift dibuka, repository & service dibuat, lalu semua ViewModel di-inject melalui `MultiProvider`. Terakhir `_AuthGate` memilih `LoginView` atau `HomeView` sesuai sesi akun.
2. **Login** — `LoginView` memanggil `AuthViewModel.signIn()`. Bila Supabase terkonfigurasi, login dilakukan ke Supabase Auth sungguhan; bila belum, mode demo lokal mencatat email di SharedPreferences agar aplikasi tetap bisa didemokan offline. `AuthViewModel.restoreSession()` memulihkan sesi saat aplikasi dibuka kembali.
3. **Tekan Start** — View hanya memanggil intent `TimerViewModel.start()`. ViewModel meminta izin notifikasi secara kontekstual (Android 13+), mengambil GPS lewat `LocationService` (Geolocator, bila diizinkan & fitur catatan lokasi aktif), menyalakan `TimerService`, mencatat `finishAt`, menjadwalkan notifikasi lokal di `finishAt` (`zonedSchedule`), serta menyimpan checkpoint ke SharedPreferences.
4. **Setiap 100 ms** — `TimerService` berdetak: `Timer.periodic` hanya pemicu, sisa waktu dihitung ulang dari jangkar `Stopwatch` (`remaining = total − elapsed`) sehingga tidak ada drift walaupun callback terlambat. ViewModel meneruskan nilai ke UI lewat `notifyListeners()`; ring dihaluskan `TweenAnimationBuilder`.
5. **Pause / Resume / Reset / Skip** — ViewModel membekukan/melanjutkan jangkar Stopwatch dan membatalkan/menjadwalkan ulang notifikasi dengan ID yang sama; UI berpindah fase tanpa logika waktu apa pun di layer View. Skip menyimpan sesi dengan `completed = false`.
6. **Sesi selesai** — saat `remaining ≤ 0`, ViewModel menyimpan `PomodoroSession` (mode, durasi terencana & aktual, waktu selesai, koordinat GPS) ke Drift, membunyikan `ding.wav`, memperbarui jumlah sesi selesai, lalu menentukan mode berikutnya (fokus → istirahat pendek; setiap 4 fokus → istirahat panjang). Layar Riwayat & Statistik berubah otomatis karena membaca stream Drift. Bila Supabase terkonfigurasi, `SupabaseSyncService` mendorong sesi ke cloud (local-first: offline pun sesi aman tersimpan & antre untuk sync).
7. **CRUD Tugas** — `TasksView` memakai dialog form untuk tambah/edit; `TaskViewModel` menulis ke Drift (stream → UI dinamis) dan sync ke Supabase bila terhubung. Hapus selalu melalui `AlertDialog` konfirmasi dan `SnackBar`.
8. **FCM** — `FcmService.init()` meminta izin, mengambil token (`getToken`), mendengarkan `onTokenRefresh` untuk disimpan ke tabel Supabase `device_tokens`, serta memasang handler foreground/background (`firebaseMessagingBackgroundHandler`, top-level dengan `@pragma('vm:entry-point')`). Demo push dilakukan dari Firebase Console ke token tersebut; pesan foreground ditampilkan sebagai SnackBar/informasi di aplikasi.

**Alasan pemilihan Provider + ChangeNotifier:** pemetaan MVVM-nya paling literal (ViewModel extends `ChangeNotifier`, View memakai `context.watch/read`), tanpa codegen dan tanpa "magic" service-locator, sehingga alur kode dapat dijelaskan baris per baris. GetX dihindari karena navigasi & DI-nya tersembunyi; Riverpod/Bloc menawarkan alternatif, tetapi Provider adalah pola resmi pada panduan arsitektur Flutter.

## 4. Pemetaan Syarat Tugas → Fitur

| Syarat (PDF UAS) | Implementasi |
|---|---|
| Nama project `uas_nama_depan` | package `uas_rizal`, applicationId `com.rizalsuryawan.uas_rizal`, label "Uas Rizal Pomodoro" |
| Arsitektur MVVM | `models/`, `viewmodels/`, `views/`, `services/`, `repositories/` |
| Minimal 5 menu | 6 menu: Fokus, Riwayat, Statistik, Tugas, Profil, Pengaturan |
| Integrasi API (login/registrasi) | Supabase Auth + PostgREST; skema & RLS di `docs/supabase_schema.sql` (mode demo lokal bila kredensial belum dipasang) |
| CRUD dinamis terintegrasi backend | Sesi & Tugas: Drift lokal (sumber kebenaran UI) + sync Supabase local-first |
| Button, ListView, Alert, Gambar, Icon | Material 3 buttons & FAB, ListView.builder, AlertDialog, ikon aplikasi kustom + aset bunyi |
| Multimedia, GPS, Toast/SnackBar, AlertDialog, FCM | `ding.wav` (audioplayers), Geolocator, SnackBar, AlertDialog konfirmasi, FCM token + handler + tabel `device_tokens` |
| APK release + icon aplikasi | `flutter build apk --release` signed keystore sendiri (`android/key.properties` + `upload-keystore.jks`), launcher icon custom via flutter_launcher_icons |
| Screenshot tiap layar | `docs/screenshots/` (13 berkas) dalam ZIP pengumpulan |

## 5. Teknologi

Flutter 3.44 / Dart 3.12 · provider · drift + drift_flutter (SQLite) · shared_preferences · flutter_local_notifications + timezone · geolocator · audioplayers · supabase_flutter · firebase_core + firebase_messaging · intl · uuid · flutter_launcher_icons.

## 6. Cara Menjalankan & Build

```bash
flutter pub get
flutter run                      # demo lokal offline penuh

# Dengan Supabase (setelah menjalankan docs/supabase_schema.sql):
flutter run \
  --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=eyJ...

# FCM: letakkan google-services.json di android/app/, jalankan ulang.
# Push demo: Firebase Console → Messaging → Send test message → tempel token dari menu Profil.

flutter build apk --release       # APK signed di build/app/outputs/flutter-apk/
SQLITE3_SYSTEM_LIB=/usr/lib/libsqlite3.so flutter test   # 6 test (4 unit timer + 2 widget)
```

## 7. Pengujian

- Unit test `TimerService`: remaining berkurang, pause membekukan, resume melanjutkan, `onFinished` tepat sekali, reset nol — **lulus**.
- Widget test: LoginView menampilkan identitas & form; `TimerViewModel` start/pause/reset tanpa crash — **lulus**.
- Smoke test manual di emulator (APK release): login tamu, mulai sesi (dialog izin notifikasi muncul kontekstual), pause, skip → sesi tersimpan di Riwayat **dengan koordinat GPS**, statistik berubah (25m & grafik 7 hari), CRUD tugas (tambah via dialog) tampil dengan badge, semua menu & dialog berfungsi.

## 8. Catatan Kredensial

Mode demo lokal aktif otomatis selama `SUPABASE_URL`/`SUPABASE_ANON_KEY` dan `google-services.json` belum dipasang — seluruh fitur inti (timer, riwayat, statistik, tugas, GPS, notifikasi lokal, bunyi) tetap berfungsi penuh offline. Pemasangan kredensial cukup lewat `--dart-define` (Supabase) dan penempatan `google-services.json` (Firebase); tidak ada perubahan kode. Kunci `service_role` Supabase tidak pernah dimasukkan ke aplikasi; keamanan data pengguna dijaga Row Level Security per `auth.uid()`.

---

*Disusun oleh Rizal Suryawan — NIM 241011750067 — untuk UAS Mobile Programming, Universitas Pamulang.*
