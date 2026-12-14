# Uas Rizal Pomodoro — UAS Mobile Programming

Aplikasi Pomodoro modern berbasis **Arsitektur MVVM** untuk UAS Mobile Programming.

| Identitas | Keterangan |
|---|---|
| Nama | Rizal Suryawan |
| NIM | 241011750067 |
| Program Studi | Sistem Informasi S-1, Universitas Pamulang |
| Mata Kuliah | Mobile Programming (Semester IV, TA 2026/2027) |
| Dosen Pengampu | Samso Supriyatna, S.Kom., M.Kom |
| Nama project | `uas_rizal` (package) · `com.rizalsuryawan.uas_rizal` (applicationId) |

## Fitur

- **Timer Pomodoro anti-drift** — Stopwatch (monotonic clock) sebagai jangkar + `Timer.periodic` 100 ms sebagai heartbeat; sisa waktu selalu dihitung ulang `total − elapsed`.
- **6 menu**: Fokus (Timer), Riwayat, Statistik, Tugas (CRUD), Profil, Pengaturan.
- **Animasi premium**: ring progress `CustomPainter` + `TweenAnimationBuilder`, transisi warna per mode (`AnimatedContainer`), tukar ikon play/pause (`AnimatedSwitcher`), indikator siklus (`AnimatedContainer` + `easeOutBack`), denyut selesai (`AnimatedScale` elastic).
- **GPS** — Geolocator mencatat koordinat saat sesi dimulai, tampil di Riwayat.
- **Notifikasi lokal terjadwal** — `flutter_local_notifications` `zonedSchedule` di waktu selesai; izin `POST_NOTIFICATIONS` diminta kontekstual saat Start pertama.
- **Multimedia** — bunyi selesai `assets/sounds/ding.wav` (audioplayers) + ikon aplikasi kustom (tomato ring).
- **Local-first & cloud-ready** — Drift (SQLite) sumber kebenaran UI; Supabase (Auth + PostgREST) lapisan sync bila kredensial tersedia; FCM token + handler bila `google-services.json` tersedia. Tanpa kredensial pun aplikasi berfungsi penuh offline (mode demo lokal).

## Arsitektur (MVVM)

```
lib/
├── main.dart                  # composition root: init Supabase/Firebase bila ada, MultiProvider
├── core/theme/app_theme.dart  # Material 3 dark-first
├── models/                    # data murni: PomodoroSession, TaskItem, TimerSettings, TimerMode
├── services/                  # mekanisme: timer, notifikasi, FCM, lokasi, audio
├── repositories/              # sumber data: Drift lokal, Supabase sync, SharedPreferences
├── viewmodels/                # ChangeNotifier: timer, auth, history, task, settings
├── views/                     # StatelessWidget: login, register, 6 menu
└── widgets/                   # progress ring, control buttons, session dots, session tile
```

Alur: **View** hanya membaca state & memanggil intent → **ViewModel** (`ChangeNotifier`) menjalankan logika presentasi → **Service** mengeksekusi mekanisme (ticker, notifikasi, GPS) → **Repository** menentukan sumber data (lokal/cloud).

## Menjalankan

```bash
flutter pub get
# Mode demo lokal (offline penuh):
flutter run

# Dengan Supabase (jalankan docs/supabase_schema.sql dulu di SQL Editor):
flutter run \
  --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=eyJhbGciOi...

# FCM: letakkan google-services.json di android/app/ lalu jalankan ulang.
```

## Build APK Release (sudah signed)

```bash
flutter build apk --release
# -> build/app/outputs/flutter-apk/app-release.apk
```

Signing memakai `android/key.properties` + `android/app/upload-keystore.jks`
(lihat wiring di `android/app/build.gradle.kts`).

## Test

```bash
SQLITE3_SYSTEM_LIB=/usr/lib/libsqlite3.so flutter test
```

- `test/timer_service_test.dart` — unit test anti-drift: remaining, pause, resume, selesai sekali, reset.
- `test/widget_test.dart` — LoginView tampil; TimerViewModel start/pause/reset aman.

## Pemetaan syarat UAS

| Syarat PDF UAS | Bukti di aplikasi |
|---|---|
| Project `uas_nama_depan` | package `uas_rizal`, applicationId `com.rizalsuryawan.uas_rizal`, label "Uas Rizal Pomodoro" |
| Arsitektur MVVM | folder `models/viewmodels/views/services/repositories` |
| Minimal 5 menu | 6 menu NavigationBar |
| Integrasi API (login/registrasi) | Supabase Auth + PostgREST (mode demo lokal bila belum dikonfigurasi) |
| CRUD dinamis + backend | CRUD sesi & tugas: Drift lokal + sync Supabase |
| Multimedia + GPS + Toast/SnackBar + AlertDialog + FCM | ding.wav, Geolocator, SnackBar, AlertDialog, FcmService token+handler |
| Button, ListView, Alert, Gambar, Icon | Material 3 buttons, ListView, AlertDialog, ikon & aset kustom |
| APK release + icon aplikasi | `flutter build apk --release` signed, launcher icon custom |
| Screenshot tiap layar | folder `docs/screenshots/` |
