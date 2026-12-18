# Ritme • Fokus & Pomodoro Timer

Rizal Suryawan | 241011750067 | 04SIFE002 | Individu

## Tujuan

Mahasiswa dapat membagi pekerjaan menjadi interval fokus dan jeda, memperkirakan jumlah sesi untuk setiap tugas, lalu meninjau waktu belajar dari riwayat. Timer dapat digunakan saat jaringan terputus.

## Arsitektur MVVM

View menampilkan data dan menangkap tindakan. TaskViewModel menangani judul, catatan, estimasi serta status tugas. Model TaskItem dan PomodoroSession memetakan data lokal ke format API. LocalSessionRepository menghubungkan ViewModel dengan Drift. SupabaseSyncService mengirim perubahan dan mengambil data akun melalui PostgREST.

## Alur akun

AuthViewModel memulihkan sesi saat aplikasi dibuka. Supabase Auth menangani pendaftaran dan login jika dikonfigurasi. Pada pergantian akun, Provider membentuk kembali ViewModel sesuai identitas pengguna. Data tamu tetap lokal.

## Waktu dan multimedia

Stopwatch mengukur waktu yang berlalu. Timer periodik memperbarui indikator dan angka pada layar. Saat sesi berakhir, aplikasi menyimpan durasi dan status selesai. Lokasi hanya disertakan jika fitur aktif dan izin diberikan. Audio menandai akhir sesi. Notifikasi lokal menampilkan hitung mundur, sedangkan Firebase Cloud Messaging menerima pesan jarak jauh.

## Pengelolaan data

Saat tugas disimpan, Drift memperbarui daftar melalui stream. Operasi tambah dan ubah mengirim upsert. Operasi hapus mencatat ID dalam antrean SQLite sebelum menghapus baris lokal. Setelah server menerima penghapusan, aplikasi menghapus catatan antrean. Jika koneksi gagal, perubahan dicoba kembali ketika aplikasi aktif atau data berubah. Versi lokal mencegah hasil sinkronisasi lama menimpa perubahan baru yang dibuat selama proses tersebut.

## Profil

Pengguna memilih kamera atau galeri. Aplikasi menyimpan berkas gambar dalam kolom BLOB SQLite per akun. Akun daring memakai Supabase Storage dengan jalur privat berdasarkan ID pengguna. Dialog meminta konfirmasi sebelum penghapusan foto.

## Pengujian

Sebelas tes otomatis meliputi validasi akun, perhitungan timer, widget login, kontrol timer, isolasi data, antrean hapus, dan penyimpanan foto. Dokumentasi layar dibuat melalui render widget Flutter dengan data contoh. Pengujian perangkat mencakup login dua akun, sinkronisasi setelah offline, kamera, izin lokasi, suara, FCM serta instalasi APK.
