# Modul 5: Dashboard, Profile & Eco Challenge

[Kembali ke README utama](../README.md)

## Deskripsi

Dashboard menjadi pusat kendali pengguna di aplikasi WiseFit. Halaman ini menampilkan ringkasan statistik wardrobe, dampak (uang dan karbon yang dihemat), progres eco challenge, serta data profil pengguna. Dari sini pengguna juga dapat mengubah profil, mengikuti dan mengelola eco challenge, atau menghapus akun.

Flutter menangani tampilan dan interaksi pengguna. Perhitungan statistik, penyimpanan data, dan pemeriksaan hak akses dilakukan oleh backend Django (app `dashboard`) melalui REST API, jadi angka di aplikasi sama dengan versi web.

## Fitur

### Pengguna biasa

- **Create:** mengikuti eco challenge baru (*join*). Data wardrobe yang dianalisis berasal dari input di modul lain (Worth to Buy dan Carbon Footprint) dan otomatis masuk ke statistik dashboard.
- **Read:** melihat statistik wardrobe, money saved, carbon saved, progres eco challenge, daftar challenge (semua atau yang diikuti saja), dan profil.
- **Update:** mengubah data profil (nama, email, nomor telepon, alamat) dan memperbarui progres eco challenge yang diikuti.
- **Delete:** keluar dari eco challenge dan menghapus akun secara permanen setelah konfirmasi password.

Statistik yang ditampilkan di dashboard:

| Kartu | Arti |
|---|---|
| Total Item | Jumlah pakaian di wardrobe |
| Total Wears | Jumlah pemakaian yang tercatat |
| Skor | Skor keberlanjutan |
| Money saved | Estimasi uang yang dihemat |
| Carbon saved | Estimasi karbon yang dihemat (kg) |
| Avg CPW | Rata-rata biaya per pemakaian |
| Total Spent | Total pengeluaran untuk pakaian |
| Eco Challenge | Jumlah challenge aktif dan selesai |

### Admin

- Membuat eco challenge baru (judul, deskripsi, target, satuan, tanggal mulai, dan tanggal selesai). Pembatasan peran diperiksa oleh backend. Jika akun biasa mencoba membuat challenge, pesan penolakan dari server ditampilkan.

## Alur Penggunaan

### Dashboard dan profil

1. Pengguna masuk melalui halaman login bersama (`SessionLoginScreen`).
2. Buka **MY DASHBOARD** untuk melihat ringkasan wardrobe, dampak, eco challenge, dan informasi profil.
3. Tekan **Edit Profil** untuk mengubah data akun dan kontak, lalu **Simpan perubahan**.
4. Dashboard dimuat ulang otomatis setelah profil tersimpan, dan juga lewat tombol refresh atau tarik untuk menyegarkan.

### Eco challenge

1. Dari dashboard, buka kartu **Eco Challenge → Lihat & ikuti challenge**.
2. Gunakan filter **Semua** atau **Diikuti**.
3. Tekan **Ikuti** (atau **Ikuti lagi** jika sebelumnya keluar) untuk bergabung.
4. Pada challenge yang diikuti, tekan **Update progres** untuk memasukkan angka progres terbaru. Progres ditampilkan dengan bar dan label status.
5. Tekan **Keluar** lalu konfirmasi untuk meninggalkan challenge.
6. Admin dapat menekan **Buat challenge** untuk menambahkan challenge baru.

### Hapus akun

1. Dari dashboard, tekan **Hapus Akun**.
2. Masukkan password sebagai konfirmasi, lalu tekan **Hapus akun saya**.
3. Setelah berhasil, aplikasi kembali ke halaman awal dan meminta pengguna login lagi.

## Integrasi dengan Backend

Autentikasi menggunakan **DRF TokenAuthentication**:

```http
Authorization: Token <token>
```

Modul ini tidak punya form login sendiri. Token diambil dari sesi bersama hasil login `WorthToBuyApi` dan diberikan ke `DashboardMain` lewat parameter `sessionToken`, jadi pengguna cukup login sekali. Jika token kosong, halaman menampilkan pesan bahwa sesi belum aktif.

### Endpoint Modul 5

Semua path berikut menggunakan awalan `/api/dashboard/`.

| Method | Path | Fungsi |
|---|---|---|
| GET | `summary/` | Mengambil statistik wardrobe dan profil ringkas |
| GET, PATCH | `profile/detail/` | Melihat atau mengubah profil |
| DELETE | `profile/delete/` | Menghapus akun (body: `password`) |
| GET, POST | `challenges/` | Mengambil daftar challenge (`?joined=1` untuk yang diikuti) atau membuat challenge (admin) |
| POST | `challenges/<id>/join/` | Mengikuti challenge |
| PATCH | `challenges/<id>/progress/` | Memperbarui progres (body: `progress`) |
| DELETE | `challenges/<id>/leave/` | Keluar dari challenge |

Daftar challenge dapat berupa list langsung atau objek dengan `results`. Flutter menangani kedua bentuk tersebut. Pada respons update profil, data dibaca dari `data` jika ada, atau dari body langsung.

## Penanganan Error dan State

Semua pemanggilan lewat `DashboardApi` (`lib/services/dashboard_api.dart`).

- Header `Authorization: Token <token>` dikirim otomatis. Jika token kosong, request tidak dikirim dan langsung muncul pesan "Silakan login terlebih dahulu".
- Respons `401` menghapus token dan memberi tahu pendengar (`notifyListeners`).
- Format error seragam `{success, code, message, errors}` diubah menjadi `DashboardApiException` dengan pesan yang aman ditampilkan serta error per field (`fieldErrors`). `non_field_errors` dipakai sebagai pesan umum.
- Timeout 30 detik. Kegagalan koneksi dan respons server yang tidak valid ditampilkan sebagai pesan error.
- Respons `204` dianggap berhasil tanpa isi.

Setiap halaman data punya tiga keadaan: memuat (indikator), berhasil, dan gagal (pesan dengan tombol **coba lagi** lewat `RetryMessage`). Halaman daftar challenge juga menampilkan keadaan kosong.

Validasi di sisi aplikasi:

| Form | Aturan |
|---|---|
| Edit profil | Email harus mengandung `@` (boleh kosong), nomor telepon 7–20 karakter (angka, spasi, tanda kurung, strip, `+` opsional), error per field dari server ditampilkan di bawah isian |
| Hapus akun | Password wajib diisi |
| Buat challenge | Judul wajib, target bilangan bulat > 0, tanggal mulai dan selesai wajib, tanggal selesai tidak boleh sebelum tanggal mulai |
| Update progres | Angka bulat >= 0 |

Tombol dinonaktifkan dan layar tidak bisa ditutup (`PopScope`) saat permintaan sedang berjalan. Aksi merusak (keluar challenge dan hapus akun) selalu meminta konfirmasi. Email hanya dikirim ke server jika tidak kosong.

Satuan challenge yang tersedia: `wears` (Kali pakai), `items` (Item), `days` (Hari), dan `kg_co2e` (kg CO2e).

## Struktur Implementasi

| File | Tanggung jawab |
|---|---|
| `lib/models/dashboard.dart` | Model statistik, profil, ringkasan, challenge, dan input form |
| `lib/services/dashboard_api.dart` | Komunikasi dengan API dan penanganan error Modul 5 |
| `lib/dashboard_main.dart` | Entry point modul, menerima token sesi bersama |
| `lib/screens/dashboard_page.dart` | Halaman utama: statistik, dampak, eco challenge, profil |
| `lib/screens/dashboard/dashboard_form_screen.dart` | Form edit profil |
| `lib/screens/dashboard/delete_account_screen.dart` | Konfirmasi hapus akun |
| `lib/screens/dashboard/eco_challenge_page.dart` | Daftar challenge, ikuti, update progres, keluar |
| `lib/screens/dashboard/eco_challenge_form_screen.dart` | Form buat challenge (admin) |
| `lib/theme/wisefit_theme.dart` | Warna dan gaya tema WiseFit |
| `lib/widgets/feedback.dart` | Snackbar (`showMessage`) dan `RetryMessage` bersama |

Manajemen state memakai `ChangeNotifier` (`DashboardApi`) dan `FutureBuilder` tanpa paket tambahan. Logika bisnis dan perhitungan tetap di server.

## Menjalankan dan Menguji

Gunakan Flutter SDK dengan versi Dart yang sesuai dengan `pubspec.yaml`. Pasang dependensi dan jalankan aplikasi:

```bash
flutter pub get
flutter run
```

Alamat backend bawaan adalah server PWS: `https://zidan-fauzan-wearwise.pws.cs.ui.ac.id`. Untuk backend lokal, ganti lewat `--dart-define`:

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

Untuk pengembangan melalui Chrome:

```bash
flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

Backend Django lokal perlu dijalankan terlebih dahulu dengan dependensi dan migrasi yang sudah disiapkan. Untuk Flutter web, backend juga perlu mengizinkan origin aplikasi melalui konfigurasi CORS.

Membuka modul dari menu utama (token berasal dari sesi login bersama):

```dart
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (_) => DashboardMain(sessionToken: /* token sesi login */),
  ),
);
```

Analisis kode statis:

```bash
flutter analyze
```

Skenario yang perlu dicoba secara manual dengan backend aktif:

- Dashboard memuat statistik dan profil, tombol refresh dan tarik-untuk-menyegarkan berfungsi.
- Edit profil berhasil, dan error per field dari server tampil di isian yang sesuai.
- Ikuti challenge, update progres, lalu keluar dari challenge dan ikuti lagi.
- Filter **Semua** dan **Diikuti** menampilkan data yang sesuai.
- Akun biasa membuat challenge dan menerima pesan penolakan, sedangkan admin berhasil membuatnya.
- Hapus akun dengan password salah menampilkan error, dengan password benar kembali ke halaman login.
- Token kosong atau kedaluwarsa (`401`) menampilkan pesan sesi belum aktif.

## Catatan dan Batasan

- Modul ini bergantung pada sesi login bersama. Tanpa token dari `WorthToBuyApi`, dashboard tidak dapat memuat data.
- Pembuatan challenge hanya untuk admin. Tombol **Buat challenge** tetap terlihat, dan penolakan datang dari server.
- Penghapusan akun bersifat permanen: data wardrobe, analisis, riwayat challenge, dan profil ikut terhapus.
- Aplikasi tidak menyimpan data dashboard di perangkat. Tanpa koneksi, data tidak dapat dimuat.
- Teks antarmuka memakai bahasa Indonesia.

Dokumentasi kontrak API dan perhitungan di server tersedia di dokumentasi backend Modul 5.

## AI Disclosure

- **Alat:** _Deepseek (free version)_
- **Bagian yang dibantu AI:** _Klien API, alur eco challenge, model JSON _
- **Strategi prompt:** _Message error/conflict di terminal_
- **Keterbatasan AI yang ditemui:** _AI hanya memberikan potongan-potongan kode, saya harus menggabungkannya ke tempat-tempat sesuai._
- **Perbaikan manual:** _Saya harus menggabungkan potongan kode dari AI, terlebih kalau itu perbaikan error di mana harus menambahkan / menghapus serangkaian kode, saya harus cek ke file lain tetap aman atau tidak (AI bantu review/tinjau kode saya agar dipastikan saya tidak ketinggalan untuk mengecek di file mana)_
- Seluruh keluaran AI ditinjau dan diuji sebelum digabungkan ke repositori.