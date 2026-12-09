# WiseFit

## Deskripsi Aplikasi

WiseFit adalah aplikasi sustainable fashion yang membantu pengguna membuat keputusan belanja pakaian yang lebih bijak dan memberikan rekomendasi terbaik untuk memperpanjang life cycle penggunaan pakaian.

Sebelum membeli pakaian baru, pengguna dapat mengecek apakah barang tersebut worth to buy berdasarkan harga, estimasi frekuensi pemakaian, cost per wear, material, serta estimasi carbon footprint. Setelah barang dimiliki, pengguna dapat memasukkannya ke dalam digital wardrobe untuk memantau seberapa sering pakaian digunakan. Untuk pakaian lama atau rusak, aplikasi memberikan rekomendasi repair, reuse, atau recycle agar pakaian tidak langsung dibuang.  

## Daftar Modul Rencana
### 1. Wardrobe Management

**Penanggung jawab:** Ali Jundi Qowi (2506611585)

- **Create:** Menambahkan pakaian baru ke wardrobe (nama, kategori, material, harga, tanggal beli, foto)
- **Read:** Melihat daftar dan detail pakaian, termasuk jumlah pemakaian
- **Update:** Mengubah data pakaian dan menambah jumlah pemakaian
- **Delete:** Menghapus pakaian dari wardrobe

### 2. Worth to Buy Analyzer

**Penanggung jawab:** Khalishah Nafisah (2506605840)

- **Create:** Menginput calon barang beserta harga, material, dan estimasi frequency of use, lalu menghitung cost per wear dan purchase score
- **Read:** Melihat hasil analisis dan riwayat pengecekan calon barang
- **Update:** Mengubah data input atau estimasi pemakaian untuk menghitung ulang purchase score
- **Delete:** Menghapus calon barang dan hasil analisisnya
- **Role Analyzer:** Mengelola database referensi pakaian melalui ruang khusus
  setelah login: tambah, lihat, edit, hapus, serta simpan sebagai draft atau
  terbitkan ke katalog user. Referensi terbit dapat digunakan sebagai isian awal
  analisis pribadi user.

### 3. Carbon Footprint & Sustainability

**Penanggung jawab:** Zidan Fauzan Ikrar (2506589616)

- **Create:** Membuat estimasi carbon footprint pakaian berdasarkan material dan kategori
- **Read:** Melihat hasil estimasi, sustainability score, dan comparison antar pakaian atau material
- **Update:** Mengubah material atau kategori untuk menghitung ulang estimasi dan sustainability score
- **Delete:** Menghapus data estimasi carbon footprint

### 4. Repair & Clothing Lifecycle

**Penanggung jawab:** Raden Stanislaus Airell Prakosa Sinaga (2506657251)

- **Create:** Mencatat kondisi pakaian dan membuat rekomendasi repair, reuse, atau recycle
- **Read:** Melihat riwayat kondisi pakaian, rekomendasi, dan repair guide
- **Update:** Memperbarui kondisi pakaian dan status tindak lanjut rekomendasi
- **Delete:** Menghapus catatan kondisi dan rekomendasi

### 5. Dashboard, Profile, & Eco Challenge

**Penanggung jawab:** Brigitta Elissa Rebecca Simanjuntak (2506601855)

- **Create:** Menginput data ke database untuk dianalisis dan mengikuti eco challenge baru
- **Read:** Melihat statistik wardrobe, money saved, carbon saved, progres eco challenge, dan profile
- **Update:** Mengubah data profile, progres eco challenge, dan data database yang sudah diinput
- **Delete:** Menghapus data database yang tidak diperlukan dan keluar dari eco challenge

## Public API / Mock API

- [Climatiq](https://www.climatiq.io/docs/api-reference)

## Tautan Deployment PWS

- [PWS](https://zidan-fauzan-wearwise.pws.cs.ui.ac.id)

## Design Plan

- [Figma Web](https://www.figma.com/design/PVHrNdTOolsl7Ke1kR2Fv8/Untitled?node-id=0-1&p=f&t=FQ7cldO460FBvFS6-0)
- [Figma Mobile](https://www.figma.com/design/PVHrNdTOolsl7Ke1kR2Fv8/Untitled?node-id=222-418)
- Logo WiseFit:

  <img src="android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png" alt="Logo WiseFit" width="120">

## Peran Pengguna

### 1. User
- Input pakaian yang ingin dibeli
- Cek Worth-to-Buy Score
- Cek Carbon Footprint
- Mendapat rekomendasi life cycle pakaian
- Menyimpan wardrobe

### 2. Analyzer
- Akun khusus untuk mengelola referensi pakaian, berbeda dari user yang melakukan analisis pribadi.
- Mengisi identitas, harga, bahan/berat, dan sumber referensi; mengelola draft serta publikasi.
- Role diberikan admin melalui grup `Analyzer`, bukan dipilih saat registrasi.
- Setelah login diarahkan ke `/worth-to-buy/workspace/`.

### 3. Admin
- Mengelola data user
- Monitor perilaku user atau problem

## Alur Integrasi Data Aplikasi Mobile (Flutter) dan Situs Web PWS (Django) melalui Django REST Framework

### 1. Gambaran Umum

Aplikasi mobile tidak mengakses database secara langsung. Semua data lewat satu web service yang sama dengan yang melayani situs web, sehingga data di web dan di mobile selalu konsisten.

```
+-------------------+     HTTP (JSON)      +---------------------------+      ORM      +----------+
|  Aplikasi Flutter | <-------------------> |  Django + DRF (di PWS)    | <-----------> | Database |
|  (Android / web)  |  GET/POST/PUT/DELETE  |  urls -> view -> serializer|               |          |
+-------------------+                       +---------------------------+               +----------+
                                                       ^
                                                       |  HTML (template)
                                              +--------+---------+
                                              |  Situs web (PWS) |
                                              +------------------+
```

Prinsipnya: **satu backend, dua klien** (browser lewat template HTML, Flutter lewat JSON).

### 2. Pembagian Repositori dan Tanggung Jawab

| Repositori | Isi | Perubahan terkait integrasi |
|---|---|---|
| Repo Django | Backend dan situs web PWS | Serializer, view/viewset API, `urls.py` API, pengaturan CORS/CSRF, `requirements.txt` |
| Repo Flutter | Aplikasi mobile | Model Dart, service pemanggil API, halaman yang menampilkan data |

Mengubah backend menjadi REST adalah commit di **repo Django**, lalu di-deploy ulang ke PWS. Repo Flutter hanya memakai hasilnya.

### 3. Sisi Django (Penyedia Data)

#### 3.1 Alur satu request di backend

1. Request masuk ke URL, misalnya `/api/v1/items/`.
2. `urls.py` (router DRF) meneruskan ke view/viewset yang sesuai.
3. View memeriksa izin (`permission_classes`), misalnya wajib login.
4. View mengambil atau mengubah data lewat ORM (model Django).
5. **Serializer** mengubah objek model menjadi JSON (atau sebaliknya, memvalidasi JSON dari klien menjadi objek model).
6. Response dikirim dengan status code yang sesuai (200, 201, 400, 401, 403, 404).

#### 3.2 Komponen yang perlu ada

| Komponen | Fungsi |
|---|---|
| `serializers.py` | Mendefinisikan field yang dikirim/diterima dan aturan validasi |
| `api_views.py` | Logika endpoint (list, detail, create, update, delete) |
| `api_urls.py` | Daftar path endpoint, di-include dari `urls.py` utama |
| `permissions.py` | Aturan akses (misalnya hanya pemilik data yang boleh mengubah) |

#### 3.3 Pengaturan yang wajib untuk akses dari Flutter

```python
# settings.py
INSTALLED_APPS += ["rest_framework", "corsheaders"]
MIDDLEWARE.insert(0, "corsheaders.middleware.CorsMiddleware")

ALLOWED_HOSTS = ["<domain-pws>", "localhost", "127.0.0.1", "10.0.2.2"]
CSRF_TRUSTED_ORIGINS = ["https://<domain-pws>"]

# Hanya untuk Flutter web (Chrome); sesuaikan origin yang dipakai
CORS_ALLOWED_ORIGINS = ["http://localhost:<port-flutter-web>"]
CORS_ALLOW_CREDENTIALS = True
```

Jika memakai autentikasi berbasis cookie/session dari Flutter web, atur juga `SESSION_COOKIE_SAMESITE` dan `SESSION_COOKIE_SECURE` agar cookie terkirim lintas origin.

### 4. Sisi Flutter (Pengguna Data)

#### 4.1 Komponen

| Komponen | Fungsi |
|---|---|
| `config.dart` | Menyimpan `baseUrl` (lokal atau PWS) |
| `models/*.dart` | Kelas Dart dengan `fromJson` dan `toJson`, mewakili struktur JSON dari serializer |
| `services/*.dart` | Fungsi yang memanggil endpoint (`http` atau `CookieRequest`) |
| `screens/*.dart` | Halaman modul yang menampilkan data (FutureBuilder/state) |

#### 4.2 Base URL per lingkungan

| Lingkungan | Base URL |
|---|---|
| Flutter web (Chrome), backend lokal | `http://localhost:8000` |
| Emulator Android, backend lokal | `http://10.0.2.2:8000` |
| Produksi (PWS) | `https://<domain-pws>` |

### 5. Alur Data End-to-End

#### 5.1 Membaca data (GET)

1. Pengguna membuka halaman modul di aplikasi.
2. Halaman memanggil service, misalnya `fetchItems()`.
3. Service mengirim `GET {baseUrl}/api/v1/items/`.
4. Django memproses (view, izin, ORM) lalu serializer menghasilkan JSON.
5. Flutter menerima response, memeriksa status code, dan men-decode JSON (`jsonDecode(utf8.decode(res.bodyBytes))`).
6. JSON diubah menjadi daftar objek Dart lewat `fromJson`.
7. UI dibangun ulang dan menampilkan data (loading, error, dan data kosong ditangani).

#### 5.2 Menulis data (POST/PUT/DELETE)

1. Pengguna mengisi form di aplikasi dan menekan simpan.
2. Flutter membuat JSON dari input (`jsonEncode` atau `toJson`) dan mengirim `POST {baseUrl}/api/v1/items/` dengan header `Content-Type: application/json`.
3. Django memvalidasi lewat serializer. Jika tidak valid, balasan `400` berisi pesan error per field.
4. Jika valid, data disimpan ke database dan balasan `201` berisi data yang tersimpan.
5. Flutter menampilkan pesan sukses/gagal dan memuat ulang daftar.
6. Perubahan itu otomatis juga terlihat di situs web, karena database-nya sama.

#### 5.3 Autentikasi (jika endpoint butuh login)

- **Session/cookie**: Flutter memakai `CookieRequest` (paket `pbp_django_auth`). Login ke endpoint login Django, cookie disimpan, lalu dikirim otomatis di request berikutnya.
- **Token/JWT**: Flutter login, menyimpan token, dan mengirim `Authorization: Bearer <token>` di tiap request.

Akun yang sama bisa dipakai di web dan mobile, dan data yang terlihat tetap difilter per akun di sisi Django.

### 6. Contoh Pasangan Endpoint dan Kode

Contoh endpoint (ganti dengan milik kelompok):

| Method | Path | Fungsi |
|---|---|---|
| GET | `/api/v1/items/` | Daftar data |
| GET | `/api/v1/items/<id>/` | Detail satu data |
| POST | `/api/v1/items/` | Tambah data |
| PUT/PATCH | `/api/v1/items/<id>/` | Ubah data |
| DELETE | `/api/v1/items/<id>/` | Hapus data |

Contoh JSON:
```json
{ "id": 1, "name": "Contoh", "created_at": "2026-11-20T10:00:00Z" }
```

Contoh pemanggilan di Flutter:
```dart
Future<List<Item>> fetchItems() async {
  final res = await http.get(Uri.parse("$baseUrl/api/v1/items/"));
  if (res.statusCode != 200) {
    throw Exception("Gagal memuat data (${res.statusCode})");
  }
  final data = jsonDecode(utf8.decode(res.bodyBytes)) as List;
  return data.map((e) => Item.fromJson(e)).toList();
}
```
Jika API memakai pagination, daftar ada di `data['results']`.

### 7. Alur Kerja Tim dan Deployment

1. Anggota backend menambah/mengubah endpoint di repo Django (branch per modul), lalu pull request dan merge.
2. Push perubahan ke remote deployment PWS agar endpoint aktif di server.
3. Uji endpoint dengan browsable API DRF atau Postman sebelum dipakai Flutter.
4. Anggota mobile membuat model, service, dan halaman di repo Flutter (branch per modul), lalu pull request dan merge.
5. Ganti `baseUrl` ke URL PWS untuk pengujian akhir dan build APK.
6. Perbarui README (daftar endpoint, tautan Figma, tautan APK).

### 8. Masalah Umum

| Gejala | Penyebab umum | Solusi |
|---|---|---|
| Request gagal di Chrome, tanpa response | CORS belum diizinkan | Pasang `django-cors-headers` dan izinkan origin Flutter web |
| `400 DisallowedHost` | Host belum ada di `ALLOWED_HOSTS` | Tambahkan domain/IP yang dipakai |
| `403` pada POST | CSRF/izin | Periksa `CSRF_TRUSTED_ORIGINS`, autentikasi, dan `permission_classes` |
| `401` | Belum login atau token hilang | Pastikan login dan header/cookie terkirim |
| Emulator Android tidak bisa terhubung | Memakai `localhost` | Pakai `10.0.2.2` |
| Error saat parsing JSON | Model Dart tidak cocok dengan JSON | Cocokkan nama field dan tipe, periksa pagination |
| Karakter rusak (misalnya `Ã©`) | Decode tanpa UTF-8 | Pakai `utf8.decode(res.bodyBytes)` |

## Tautan Aplikasi dan Video Promosi

- **APK (Bitrise):** [Install WiseFit](https://app.bitrise.io/app/157a295d-b4ce-43ae-ae83-1859b774d573/installable-artifacts/95085c67849109b7/public-install-page/433a1fecf5bc1e0b6ab71ab5ded7b542)
- **APK (GitHub Releases):** [Rilis terbaru](https://github.com/pbp-kelompok-e9-2026/WiseFitMobile/releases/latest)
- **Video promosi:** [YouTube](https://youtube.com/shorts/38HeJpnQBGo?feature=share)

## Dokumentasi Modul 1

Panduan fitur, alur penggunaan, integrasi API, aturan akses, dan pengujian implementasi mobile tersedia di [Modul 1 — Wardrobe Management](https://github.com/pbp-kelompok-e9-2026/WiseFitMobile/blob/Modul-1/docs/modul-1.md).

## Dokumentasi Modul 2

Panduan fitur, alur penggunaan, integrasi API, aturan akses, dan pengujian implementasi mobile tersedia di [Modul 2 — Worth to Buy Analyzer](docs/modul-2.md).

## Dokumentasi Modul 3

Panduan fitur, alur penggunaan, integrasi API, aturan akses, dan pengujian implementasi mobile tersedia di [Modul 3 — Carbon Footprint](docs/modul-3.md).

## Dokumentasi Modul 4

Panduan fitur, alur penggunaan, integrasi API, aturan akses, dan pengujian implementasi mobile tersedia di [Modul 4 — Repair & Clothing Lifecycle](docs/modul-4.md).

## Dokumentasi Modul 5

Panduan fitur, alur penggunaan, integrasi API, aturan akses, dan pengujian implementasi mobile tersedia di [Modul 5 — Dashboard, Profile, & Eco Challenge](docs/modul-5.md)
