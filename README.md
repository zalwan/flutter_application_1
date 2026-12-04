# Ruang Media

Praktikum Pertemuan 13 Mobile Programming, Universitas Pamulang.

| Identitas | Keterangan |
| --- | --- |
| Nama | RIZAL SURYAWAN |
| NIM | 241011750067 |
| Kelas | 04SIFE002 |

## Menjalankan di Android

Siapkan Flutter dengan Dart 3.12.2 atau yang lebih baru dan perangkat atau emulator Android (API 24+). Dari direktori proyek, jalankan:

```bash
flutter pub get
flutter run
```

- **Audio Player** menyediakan Play, Pause, Stop, durasi, dan progres. Gunakan sampel Gelombang, pilih file audio dari perangkat, atau masukkan URL HTTPS langsung ke file.
- **Video Player** menyediakan Play, Pause, durasi, dan progres. Gunakan sampel Orbit, pilih file video dari perangkat, atau masukkan URL HTTPS langsung ke file.
- **Maps & GPS** menampilkan peta OpenStreetMap. Ketuk **Lokasi saya** dan beri izin saat aplikasi digunakan untuk menampilkan marker serta latitude dan longitude. Jika layanan lokasi nonaktif atau izin ditolak permanen, aplikasi menyediakan tombol untuk membuka pengaturan.

Koneksi internet dibutuhkan untuk memuat peta dan memutar media dari URL. Sampel bawaan tersedia secara lokal. Jika pemutar belum menerima durasi total, waktu yang telah diputar tetap tampil.

## Arsitektur

| Modul | Model | ViewModel | View |
| --- | --- | --- | --- |
| Audio | `AudioModel` membungkus API `audioplayers` | `AudioViewModel` mengatur sumber, perintah, durasi dan progres | `AudioPage` |
| Video | `VideoModel` memilih jenis sumber untuk `video_player` | `VideoViewModel` mengatur inisialisasi, pemutaran, dan siklus hidup pemutar | `VideoPage` |
| Maps | `LocationModel` membungkus API `geolocator` | `MapsViewModel` mengelola izin, status GPS, dan koordinat | `MapsPage` merender peta dan marker |

Jalankan `flutter analyze` dan `flutter test` untuk memeriksa proyek.

[Laporan praktikum (PDF)](output/pdf/241011750067_RIZAL%20SURYAWAN.pdf)
