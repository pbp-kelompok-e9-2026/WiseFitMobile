# Modul 1: Wardrobe Management

**Penanggung jawab:** Ali Jundi Qowi (2506611585)

[Kembali ke README utama](../README.md)

## Deskripsi

Wardrobe Management berfungsi sebagai lemari pakaian digital pengguna untuk mencatat, mengelompokkan, dan memantau koleksi pakaian yang dimiliki. Aplikasi menampilkan jumlah pemakaian (*wear count*), *Cost per Wear* (CPW) otomatis, serta filter kategori pakaian.

Flutter menangani tampilan, filter kategori, dan interaksi pengguna. Penyimpanan data pakaian, perhitungan CPW, serta pemeriksaan hak akses kepemilikan dilakukan oleh backend Django melalui REST API.

## Fitur

### Pengguna biasa

- **Create:** menambahkan pakaian baru ke wardrobe (nama, kategori, material, harga, tanggal beli, dan opsional URL foto).
- **Read:** melihat daftar pakaian, filter berdasarkan kategori (*All*, *Top*, *Bottom*, *Outerwear*, *Dress*, *Footwear*, *Accessory*), serta detail pakaian termasuk jumlah pemakaian dan CPW.
- **Update:** menambah atau mengurangi jumlah pemakaian pakaian secara langsung dari daftar maupun halaman detail.
- **Delete:** menghapus pakaian dari wardrobe setelah konfirmasi.

## Alur Penggunaan

### Mengelola koleksi pakaian

1. Pengguna masuk atau mendaftarkan akun melalui halaman autentikasi bersama.
2. Dari menu utama, buka **Wardrobe**.
3. Daftar pakaian pengguna dimuat dari backend; pengguna dapat memfilter daftar berdasarkan kategori.
4. Pilih tombol **Tambah Pakaian**, lengkapi formulir (nama, kategori, material, harga, tanggal beli, dan URL foto opsional), lalu simpan.
5. Pada kartu pakaian, pengguna dapat menekan tombol **+ Pakai** untuk menambah jumlah pemakaian dan memperbarui CPW secara langsung, atau membuka detail untuk melihat rincian dan menghapus pakaian.

## Integrasi dengan Backend

Autentikasi menggunakan sesi aktif bersama (**DRF TokenAuthentication** / sesi login aplikasi utama):

```http
Authorization: Token <token>
```

Seluruh data wardrobe difilter berdasarkan pemilik akun yang sedang login (`@permission_classes([IsAuthenticated])`). Pengguna hanya dapat melihat dan mengubah koleksi pakaian miliknya sendiri.

### Endpoint Modul 1

Semua path berikut menggunakan awalan `/api/wardrobe/`.

| Method | Path | Fungsi |
|---|---|---|
| GET, POST | `/` | Mengambil daftar pakaian (mendukung query `?category=`) atau menambah pakaian baru |
| GET, PATCH, DELETE | `<uuid:item_id>/` | Melihat detail, mengubah data, atau menghapus pakaian tertentu |
| POST | `<uuid:item_id>/increment-wear/` | Menambah jumlah pemakaian (+1) dan menghitung ulang CPW |
| POST | `<uuid:item_id>/decrement-wear/` | Mengurangi jumlah pemakaian (-1) dan menghitung ulang CPW |

## Hasil Tampilan dan Penanganan Error

Data yang ditampilkan pada setiap item pakaian meliputi:

- Nama pakaian, kategori, material, dan foto pakaian.
- Harga beli dan tanggal pembelian.
- Jumlah pemakaian (`wear_count`) serta *Cost per Wear* (`harga / wear_count`).

Aplikasi menyediakan indikator *loading*, tampilan *empty state* saat lemari masih kosong, pesan validasi saat input tidak lengkap, serta notifikasi `SnackBar` apabila permintaan ke server gagal.

## Struktur Implementasi

| File | Tanggung jawab |
|---|---|
| `lib/screens/wardrobe_page.dart` | Model data pakaian (`ClothingItem`), pemanggilan REST API `/api/wardrobe/`, halaman daftar koleksi wardrobe, filter kategori, form tambah pakaian, dan tombol `+ Pakai` |
| `lib/screens/session_login_screen.dart` | Form login dan pendaftaran bersama |
| `lib/services/api_config.dart` | Konfigurasi alamat backend (`API_BASE_URL`) |

## Menjalankan dan Menguji

Gunakan Flutter SDK dengan versi Dart yang sesuai dengan `pubspec.yaml`. Pasang dependensi dan jalankan aplikasi:

```bash
flutter pub get
flutter run
```

Alamat backend bawaan adalah server PWS: `https://zidan-fauzan-wearwise.pws.cs.ui.ac.id`.

Untuk memakai backend lokal melalui emulator Android:

```bash
flutter run --dart-define=API_BASE_URL=[http://10.0.2.2:8000](http://10.0.2.2:8000)
```

Untuk pengembangan melalui Chrome:

```bash
flutter run -d chrome --dart-define=API_BASE_URL=[http://127.0.0.1:8000](http://127.0.0.1:8000)
```

Perintah pengujian Modul 1:

```bash
flutter test
```

Dokumentasi kontrak API dan implementasi server tersedia di [Dokumentasi Backend Modul 1](https://github.com/pbp-kelompok-e9-2026/WearWise/blob/Modul-1/docs/modul-1.md).