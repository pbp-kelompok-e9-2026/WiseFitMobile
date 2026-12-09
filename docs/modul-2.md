# Modul 2: Worth to Buy Analyzer

**Penanggung jawab:** Khalishah Nafisah (2506605840)

[Kembali ke README utama](../README.md)

## Deskripsi

Worth to Buy Analyzer membantu pengguna mempertimbangkan pembelian pakaian berdasarkan harga, budget, kebutuhan, dan rencana pemakaian. Aplikasi menampilkan cost per wear, purchase score, rekomendasi pembelian, serta estimasi karbon jika tersedia.

Flutter menangani tampilan dan interaksi pengguna. Penyimpanan data, perhitungan, serta pemeriksaan hak akses dilakukan oleh backend Django melalui REST API.

## Fitur

### Pengguna biasa

- **Create:** membuat analisis pembelian dari isian sendiri atau referensi di katalog.
- **Read:** melihat riwayat dan detail analisis, termasuk hasil perhitungan dan rekomendasi.
- **Update:** mengubah isian analisis, menyimpan keputusan pembelian beserta catatan, dan memperbarui estimasi karbon.
- **Delete:** menghapus analisis setelah memberikan konfirmasi.

Data analisis meliputi nama pakaian, kategori, harga, budget, perkiraan total pemakaian, target biaya per pakai, kepemilikan pakaian serupa, dan tujuan penggunaan. Pengguna juga dapat melengkapi merek, tautan produk, rencana pemakaian per bulan, material, serta berat pakaian.

### Analyzer

- Menambah, melihat, mengubah, dan menghapus referensi pakaian.
- Menyimpan referensi sebagai draft.
- Menerbitkan referensi ke katalog atau menarik publikasinya.
- Mencari dan memfilter referensi berdasarkan kategori serta status publikasi.

Referensi yang dipilih dari katalog hanya mengisi data awal pakaian. Budget, kebutuhan, dan rencana pemakaian tetap diisi oleh pengguna. Perubahan referensi tidak mengubah analisis pribadi yang sudah tersimpan.

## Alur Penggunaan

### Analisis pembelian

1. Pengguna masuk atau mendaftarkan akun melalui halaman autentikasi bersama.
2. Dari menu utama, buka **Lainnya → Worth to Buy**.
3. Pilih **Analisis baru**, atau buka **Katalog** untuk menggunakan referensi pakaian.
4. Lengkapi formulir dan simpan.
5. Aplikasi menampilkan detail hasil analisis dari backend.
6. Pengguna dapat mengubah isian, menyimpan keputusan, memperbarui estimasi karbon, atau menghapus analisis.

Analisis tersimpan dapat dibuka melalui **Worth to Buy → Riwayat → pilih analisis**.

### Pengelolaan referensi

1. Masuk menggunakan akun dengan peran Analyzer.
2. Buka **Lainnya → Worth to Buy → Referensi**.
3. Tambahkan referensi beserta harga dan sumber datanya.
4. Simpan sebagai draft atau terbitkan agar tersedia di katalog pengguna.

## Integrasi dengan Backend

Autentikasi menggunakan **DRF TokenAuthentication**:

```http
Authorization: Token <token>
```

Pendaftaran menggunakan `POST /api/auth/register/` dengan `username`, `password`, dan `password_confirm`. Login menggunakan `POST /api/auth/login/` dengan `username` dan `password`. Respons keduanya berisi token dan informasi pengguna. Setelah pendaftaran berhasil, aplikasi langsung memulai sesi pengguna.

Pada aplikasi utama, token disimpan melalui penyimpanan aman perangkat. Saat aplikasi dibuka kembali, sesi diperiksa melalui `GET /api/auth/me/`. Logout menggunakan `POST /api/auth/logout/` dan membersihkan sesi lokal.

Peran Analyzer diberikan oleh admin melalui backend dan tidak dipilih saat pendaftaran. Tab yang tersedia di Flutter mengikuti informasi hak akses pengguna dari server.

### Endpoint Modul 2

Semua path berikut menggunakan awalan `/api/worth-to-buy/`.

| Method | Path | Fungsi |
|---|---|---|
| GET | `options/` | Mengambil pilihan untuk formulir |
| GET, POST | `analyses/` | Mengambil riwayat atau membuat analisis |
| GET, PUT, PATCH, DELETE | `analyses/<id>/` | Melihat, mengubah, atau menghapus analisis |
| POST | `analyses/<id>/decision/` | Menyimpan keputusan dan catatan |
| POST | `analyses/<id>/refresh-carbon/` | Memperbarui estimasi karbon |
| GET | `catalogue/` | Mengambil referensi yang sudah diterbitkan |
| GET, POST | `references/` | Mengambil daftar atau membuat referensi |
| GET, PUT, PATCH, DELETE | `references/<id>/` | Mengelola referensi tertentu |
| POST | `references/<id>/publication/` | Mengubah status publikasi referensi |

Analisis pribadi hanya dapat diakses pemiliknya. Pemeriksaan kepemilikan dan peran dilakukan oleh backend. Akses data akun lain menghasilkan `404`, sedangkan akses dengan peran yang tidak sesuai mendapat `403`. Superuser dapat mengakses analisis pribadi dan pengelolaan referensi.

Daftar analisis, katalog, dan referensi menggunakan pagination. Katalog dan referensi mendukung pencarian serta filter kategori; daftar referensi juga mendukung filter status publikasi. Flutter membaca `results`, `count`, dan `next` dari respons daftar.

## Hasil Analisis dan Penanganan Error

Hasil dari backend meliputi:

- Cost per wear: `harga / perkiraan total pemakaian`.
- Kesesuaian harga dengan budget dan target biaya per pakai.
- Purchase score beserta rincian komponennya.
- Rekomendasi pembelian dan alasannya.
- Target jumlah pemakaian serta estimasi karbon jika tersedia.

Perubahan isian analisis mengembalikan keputusan pembelian menjadi belum diputuskan. Kegagalan estimasi karbon tidak menghalangi penyimpanan analisis.

Aplikasi menyediakan indikator loading, tampilan data kosong, pesan validasi, dan pilihan mencoba kembali saat pemuatan gagal. Pesan validasi dari server dibaca dari `errors`. Respons `401` membersihkan sesi pada layanan API Modul 2 dan mengembalikan aplikasi utama ke halaman login. Permintaan memiliki batas waktu 30 detik; kegagalan koneksi dan respons server yang tidak valid ditampilkan sebagai pesan error.

## Struktur Implementasi

| File | Tanggung jawab |
|---|---|
| `lib/models/worth_to_buy.dart` | Model pengguna, analisis, hasil, referensi, dan pagination |
| `lib/services/worth_to_buy_api.dart` | Komunikasi dengan API dan pengelolaan sesi Modul 2 |
| `lib/screens/worth_to_buy_screen.dart` | Riwayat, katalog, dan pengelolaan referensi |
| `lib/screens/garment_form_screen.dart` | Form tambah dan edit analisis maupun referensi |
| `lib/screens/analysis_detail_screen.dart` | Hasil analisis, keputusan, dan pembaruan karbon |
| `lib/screens/session_login_screen.dart` | Form login dan pendaftaran bersama |
| `lib/services/api_config.dart` | Konfigurasi alamat backend |
| `test/worth_to_buy_test.dart` | Pengujian API client dan interaksi antarmuka |

## Menjalankan dan Menguji

Gunakan Flutter SDK dengan versi Dart yang sesuai dengan `pubspec.yaml`. Pasang dependensi dan jalankan aplikasi:

```bash
flutter pub get
flutter run
```

Alamat backend bawaan adalah server PWS: `https://zidan-fauzan-wearwise.pws.cs.ui.ac.id`.

Untuk memakai backend lokal melalui emulator Android:

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

Untuk pengembangan melalui Chrome:

```bash
flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

Backend Django lokal perlu dijalankan terlebih dahulu dengan dependensi dan migrasi yang sudah disiapkan. Untuk Flutter web, backend juga perlu mengizinkan origin aplikasi melalui konfigurasi CORS.

Perintah pengujian Modul 2:

```bash
flutter test test/worth_to_buy_test.dart
```

Skenario pengujian mencakup autentikasi, validasi formulir, CRUD analisis, keputusan pembelian, penggunaan katalog, pengelolaan referensi, pagination, dan penanganan sesi yang tidak valid. Pengujian dengan mock memeriksa perilaku aplikasi tanpa memanggil server produksi. Pengujian end-to-end memerlukan backend aktif dan akun uji yang sesuai.

Dokumentasi kontrak API dan perhitungan di server tersedia di [Dokumentasi Backend Modul 2](https://github.com/pbp-kelompok-e9-2026/WearWise/blob/main/docs/modul-2.md).
