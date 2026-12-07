## Modul 3: Carbon Footprint & Sustainability (Flutter)

Sisi mobile dari modul Carbon Footprint. Aplikasi ini menghitung estimasi jejak karbon (kg CO₂e) tiap pakaian, biaya per pemakaian, dan skor keberlanjutan, lalu menampilkannya lewat REST API Django modul yang sama (`carbon_footprint`). Perhitungan dilakukan di server, jadi angka di aplikasi sama dengan versi web.

### 1. Fitur

- **Login dan daftar** memakai TokenAuthentication. Token disimpan aman di perangkat (`flutter_secure_storage`) dan dipulihkan otomatis saat aplikasi dibuka lagi.
- **Numbers**: jumlah pemakaian, biaya per pemakaian, CO₂e, dan skor untuk satu item, dengan pemilih item jika estimasinya lebih dari satu.
- **Estimates**: daftar estimasi dengan pencarian, filter bahan, urutan, scroll tanpa henti (pagination), tarik untuk menyegarkan, ubah, dan hapus.
- **Form tambah dan ubah** dengan validasi lokal dan pratinjau CO₂e langsung sebelum disimpan.
- **Ruang Analyzer** dan **Faktor emisi** untuk role `analyzer` dan `superuser`: ringkasan semua estimasi dengan filter, serta pengaturan faktor emisi bahan dan berat default kategori.
- Menu mengikuti role. Akun `analyzer` hanya melihat Ruang Analyzer dan Faktor emisi, sama seperti aturan di versi web.

### 2. Tampilan

Warna dan font mengikuti CSS proyek Django (`wearwise.css`), terlepas dari tema bawaan `main.dart`. Tema Carbon hanya berlaku di dalam modul Carbon (`CarbonThemeScope` dan `carbonRoute`), sehingga modul lain tidak terpengaruh.

| Token | Nilai | Dipakai untuk |
| --- | --- | --- |
| ink | `#1B1A17` | teks, garis, tombol utama |
| ivory | `#F4EFE6` | latar |
| sage / sageDeep | `#A8B8A1` / `#6E8468` | label Climatiq, skor |
| clay | `#B2624A` | biaya per pemakaian, error, hapus |
| olive | `#6B6A45` | batang CO₂e |

Font: Instrument Serif (judul dan angka) dan Hanken Grotesk (isi), lewat `google_fonts`.

Tata letak disesuaikan untuk layar HP: grid statistik 2 kolom (4 kolom di layar lebar), isian satu kolom, navigasi lewat drawer, dan pilihan dropdown ditampilkan sebagai bottom sheet (`PickerField`). Di layar lebar, konten dibatasi 860 px.

### 3. Struktur

```
lib/
  carbon_main.dart                      # entry mandiri untuk mencoba modul
  models/
    carbon.dart                         # model dan parsing JSON
  services/
    carbon_api.dart                     # klien API, token, error, cache opsi
  screens/carbon_footprint/
    carbon_footprint_home_page.dart     # pintu masuk: pulihkan sesi, login atau shell
    carbon_shell.dart                   # app bar, drawer, pergantian bagian
    carbon_login_page.dart
    carbon_numbers_page.dart
    carbon_estimates_page.dart
    carbon_estimate_form_page.dart
    carbon_analyzer_page.dart
    carbon_factors_page.dart
    carbon_module_widgets.dart          # widget bersama
    carbon_theme.dart                   # warna, font, tema
    carbon_format.dart                  # format dan parsing angka
test/
  carbon_api_test.dart
```

Manajemen state memakai `ChangeNotifier` dan `ListenableBuilder` tanpa paket tambahan. `CarbonApi` adalah satu-satunya sumber status login; halaman induk mendengarkannya dan otomatis berpindah antara layar login dan modul.

### 4. Integrasi API

Semua pemanggilan lewat `CarbonApi` (`lib/services/carbon_api.dart`).

| Layar | Endpoint |
| --- | --- |
| Login, daftar, keluar, pulihkan sesi | `POST /api/auth/login/`, `POST /api/auth/register/`, `POST /api/auth/logout/`, `GET /api/auth/me/` |
| Dropdown | `GET /api/carbon/options/` |
| Numbers | `GET /api/carbon/numbers/?item=<id>` |
| Daftar estimasi | `GET /api/carbon/estimates/?page=&page_size=&q=&material=&sort=` |
| Tambah, ubah, hapus | `POST /api/carbon/estimates/`, `PATCH` dan `DELETE /api/carbon/estimates/<id>/` |
| Pratinjau form | `POST /api/carbon/estimates/preview/` |
| Analyzer | `GET /api/carbon/analyzer/analysis/` |
| Faktor emisi | `GET` dan `PUT /api/carbon/analyzer/factors/`, `POST .../factors/reset/` |

Hal yang ditangani di lapisan ini:

- Header `Authorization: Token <token>` dikirim otomatis. Respons 401 menghapus sesi dan mengembalikan user ke layar login.
- Format error seragam `{success, code, message, errors}` diubah menjadi `CarbonApiException` dengan pesan yang aman ditampilkan dan error per field.
- Timeout 30 detik, serta pesan khusus untuk jaringan putus, 403, 429 (rate limit), dan 5xx.
- Pagination dibaca dari `count`, `page`, `total_pages`, dan `next`.

### 5. State, cache, dan penanganan event

Setiap layar data punya tiga keadaan yang terlihat jelas: memuat (indikator), berhasil, dan gagal (pesan dengan tombol coba lagi). Jika data lama sudah tampil dan pembaruan gagal, data lama dipertahankan dan error muncul sebagai snackbar.

| Teknik | Lokasi |
| --- | --- |
| Cache opsi dropdown di memori, dibersihkan saat faktor diubah | `CarbonApi.options()` |
| UI optimistik saat hapus: baris hilang langsung, dikembalikan jika server menolak | `carbon_estimates_page.dart` |
| Debounce 400 ms untuk pencarian dan pratinjau | estimates dan form |
| Penjaga request usang (`_requestId`) agar respons lama tidak menimpa yang baru | semua halaman data |
| Infinite scroll lewat `ScrollController` | `carbon_estimates_page.dart` |
| Tarik untuk menyegarkan | semua halaman data |
| Validasi lokal (wajib isi, rentang angka, maks 2 desimal, konfirmasi password) dan penandaan field dari error server | form, login, faktor |
| Konfirmasi sebelum hapus, keluar, dan kembalikan bawaan | `confirmCarbon` |
| Snackbar sukses dan gagal | `showCarbonSnack` |

Koma desimal diterima di semua isian angka dan diubah menjadi titik sebelum dikirim.

### 6. Konfigurasi dan menjalankan

Dependensi yang perlu ada di `pubspec.yaml`:

```
flutter pub add http google_fonts flutter_secure_storage
```

Base URL bawaan adalah server PWS. Untuk server lokal, ganti lewat `--dart-define`:

```
flutter run -t lib/carbon_main.dart
flutter run -t lib/carbon_main.dart --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

`10.0.2.2` adalah alamat komputer host dari emulator Android. Untuk perangkat fisik, pakai IP komputer di jaringan yang sama.

Membuka modul dari menu utama:

```dart
Navigator.push(
  context,
  MaterialPageRoute(builder: (_) => const CarbonFootprintHomePage()),
);
```

Catatan platform:

- **Android:** tambahkan `<uses-permission android:name="android.permission.INTERNET"/>` di `android/app/src/main/AndroidManifest.xml` agar build release bisa mengakses jaringan. `flutter_secure_storage` mungkin membutuhkan `minSdkVersion 23`.
- **Windows:** build dengan plugin butuh Developer Mode aktif.
- **Chrome (Flutter web):** backend harus mengaktifkan CORS untuk `/api/` (paket `django-cors-headers`). Tanpa itu, request diblokir browser dan aplikasi menampilkan "tidak dapat terhubung ke server".

### 7. Pengujian

```
flutter analyze
flutter test test/carbon_api_test.dart
```

`carbon_api_test.dart` memakai `MockClient` dari paket `http`, jadi tidak membutuhkan server. Yang diuji: login menyimpan token dan mengirim header `Authorization`, pemetaan error global ke pesan dan error per field, 401 membersihkan sesi, pembacaan pagination, serta format dan parsing angka.

### 8. Catatan dan batasan

- Login dan daftar tersedia di dalam modul Carbon karena aplikasi belum punya layar login bersama. Jika nanti ada, `CarbonApi` bisa diberi token dari sana lewat `TokenStore`.
- Estimasi dengan harga dihitung lewat Climatiq di server. Jika gagal, server memakai estimasi offline, ditandai "Offline estimate" di aplikasi.
- Teks halaman user memakai bahasa Inggris dan teks Ruang Analyzer memakai bahasa Indonesia, mengikuti versi web.
- Aplikasi tidak menyimpan data estimasi di perangkat. Tanpa koneksi, hanya data yang sudah tampil yang terlihat.

### 9. AI Disclosure

- **Alat:** Claude Sonnet 5.5 medium-high effort, dipakai lewat percakapan untuk membantu menulis dan meninjau kode.
- **Bagian yang dibantu AI:** klien API (autentikasi token, penanganan error, cache opsi), model JSON, tema dan widget bersama, seluruh layar modul Carbon, dan test API dengan `MockClient`.
- **Strategi prompt:** memberikan CSS proyek Django, tangkapan layar versi web, `pubspec.yaml`, dan kode kerangka awal sebagai konteks. Aturan yang disebutkan: warna mengikuti CSS Django, tampilan web disesuaikan ke layar HP, state memakai `http` tanpa paket tambahan, dan logika bisnis tetap di server.
- **Keterbatasan AI yang ditemui:** AI tidak punya Flutter SDK di lingkungannya, jadi kode tidak pernah dikompilasi atau dijalankan oleh AI dan hanya diperiksa sintaksnya. Verifikasi dilakukan sendiri dengan `flutter analyze`, `flutter test`, dan menjalankan aplikasi.
- **Perbaikan manual:** menambahkan dependensi ke `pubspec.yaml`, mengaktifkan Developer Mode di Windows, menyesuaikan import ke `material_ui`, mengganti import relatif di test menjadi import paket, menerapkan saran analyzer (null-aware element), mengaktifkan CORS di backend untuk pengujian di Chrome, dan menyambungkan modul ke menu utama.
- Seluruh keluaran AI ditinjau dan diuji sebelum digabungkan ke repositori.

