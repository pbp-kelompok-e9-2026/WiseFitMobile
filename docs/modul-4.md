## Modul 4: Repair & Clothing Lifecycle (Flutter)

**Penanggung jawab:** Raden Stanislaus Airell Prakosa Sinaga (2506657251)

Ini sisi mobile dari modul Repair & Clothing Lifecycle. Pengguna mencatat kondisi pakaian di wardrobe, lalu aplikasi menampilkan rekomendasi **repair**, **reuse**, atau **recycle** beserta status tindak lanjutnya. Semua data diambil dan disimpan lewat REST API Django dari modul yang sama (`lifecycle`). Rekomendasi juga dihitung di server, jadi hasil di aplikasi sama dengan versi web.

### 1. Fitur

- **Login:** di aplikasi utama, Lifecycle memakai token dari login bersama (`MainMenu` mengoper `sessionToken`), jadi pengguna tidak perlu login lagi. Saat dijalankan mandiri lewat `lib/lifecycle_main.dart`, modul menampilkan form login sendiri (`/api/auth/login/`). Kalau token ditolak (401), sesi dihapus dan pengguna diminta login ulang.
- **Riwayat kondisi (Read):** daftar catatan kondisi milik pengguna, masing-masing dengan nama pakaian, kondisi, jenis kerusakan, catatan, badge rekomendasi, dan status tindak lanjut. Daftar bisa diperbarui dengan tarik untuk menyegarkan.
- **Filter rekomendasi:** pil Semua / Repair / Reuse / Recycle. Filter dikirim ke server sebagai `?recommendation=`.
- **Catat kondisi (Create):** bottom sheet berisi form pilih pakaian dari Wardrobe, kondisi, jenis kerusakan, catatan opsional, dan status. Pratinjau rekomendasi otomatis langsung berubah saat kondisi diganti.
- **Ubah catatan (Update):** tombol **Edit** membuka form yang sama dengan isian terisi. Status juga bisa diganti langsung dari pil status di kartu.
- **Hapus (Delete):** tombol **Hapus** memunculkan dialog konfirmasi dulu, baru catatan dihapus.
- **Keluar:** menu avatar di app bar mengakhiri sesi. Di aplikasi utama, tombol ini memanggil logout bersama (`onLogout`) sehingga pengguna kembali ke layar login aplikasi.

Aturan rekomendasi (sama dengan server):

| Kondisi | Label | Rekomendasi |
| --- | --- | --- |
| `good` | Masih bagus | Reuse |
| `minor` | Rusak ringan | Repair |
| `major` | Rusak berat | Repair |
| `worn_out` | Tidak layak pakai | Recycle |

Status tindak lanjut: `pending` (Belum ditindaklanjuti), `in_progress` (Sedang dikerjakan), `done` (Selesai).

### 2. Tampilan

Tampilan mengikuti Figma mobile layar 07 (Lifecycle) dan 08 (Catat Kondisi), dengan palet yang sama seperti versi web.

| Token | Nilai | Dipakai untuk |
| --- | --- | --- |
| ink / inkSoft | `#1B1A17` / `#5F5A50` | teks, garis, tombol utama |
| ivory | `#F4EFE6` | latar halaman dan bottom sheet |
| line | `#CFC7B8` | garis pemisah dan border kartu |
| repairSoft / repairText | `#E3C3B4` / `#B2624A` | badge Repair, tombol Hapus |
| reuseSoft / reuseText | `#DFE5D9` / `#6E8468` | badge Reuse |
| recycleSoft / recycleText | `#E2E1D3` / `#6B6A45` | badge Recycle |
| wear / repair / reuse / recycle | `#D4C7B0` / `#CC9980` / `#85875C` / `#A8B8A1` | lingkaran alur Wear → Repair → Reuse → Recycle |

Font yang dipakai adalah Instrument Serif untuk judul dan nama pakaian, serta Hanken Grotesk untuk isi dan label. Keduanya dimuat lewat `google_fonts`.

Supaya pas di layar HP, form dibuat dalam bottom sheet yang bisa di-scroll dan ikut naik saat keyboard muncul. Tombol Edit dan Hapus di kartu otomatis pindah ke baris bawah kalau layarnya sempit.

### 3. Struktur

```
lib/
  lifecycle_main.dart                    # entry mandiri untuk mencoba modul
  models/
    lifecycle.dart                       # ConditionRecord, input form, pilihan kondisi/status, ClothingOption
  services/
    lifecycle_api.dart                   # klien API: login/logout, CRUD catatan, daftar pakaian, error
  screens/
    lifecycle_page.dart                  # halaman utama: header, alur, filter, daftar, FAB
    lifecycle/
      lifecycle_login_view.dart          # form login di dalam modul
      lifecycle_form_sheet.dart          # bottom sheet Catat Kondisi / Ubah Catatan
      lifecycle_widgets.dart             # badge rekomendasi, pil, alur lifecycle, field form
      lifecycle_theme.dart               # warna dan gaya teks
test/
  lifecycle_test.dart
```

State dikelola dengan `ChangeNotifier`, tanpa paket tambahan. `LifecycleApi` menyimpan token sesi, baik dari login bersama maupun dari form login modul. `LifecyclePage` mendengarkan perubahan dari sana, lalu otomatis berpindah antara layar login dan daftar catatan.

Di aplikasi utama, modul ini terdaftar sebagai tab **Lifecycle** di `MainMenu` (`lib/screens/menu.dart`), yang mengoper `sessionToken` dan `onLogout` dari login bersama.

### 4. Integrasi API

Semua pemanggilan dilakukan lewat `LifecycleApi` (`lib/services/lifecycle_api.dart`).

| Aksi | Endpoint |
| --- | --- |
| Login, keluar | `POST /api/auth/login/`, `POST /api/auth/logout/` |
| Daftar catatan (dan filter) | `GET /api/lifecycle/records/?page_size=100&recommendation=<repair\|reuse\|recycle>` |
| Tambah catatan | `POST /api/lifecycle/records/` |
| Ubah catatan atau status | `PATCH /api/lifecycle/records/<id>/` |
| Hapus catatan | `DELETE /api/lifecycle/records/<id>/` |
| Pilihan pakaian di form | `GET /api/wardrobe/` |

Body yang dikirim saat menambah catatan:

```json
{
  "item": "<uuid pakaian>",
  "condition": "minor",
  "damage_description": "Kancing lepas",
  "notes": "",
  "status": "pending"
}
```

Field `recommendation`, `id`, `created_at`, dan `updated_at` tidak ikut dikirim karena semuanya diisi server. Respons server sudah menyertakan label yang siap ditampilkan (`item_name`, `condition_display`, `recommendation_display`, `status_display`).

Hal-hal yang ditangani di lapisan API:

- Header `Authorization: Token <token>` dikirim otomatis. Kalau respons 401, sesi dihapus.
- Format error kelompok `{success, code, message, errors}` (dan juga `detail` dari DRF) diubah menjadi `LifecycleApiException`, berisi pesan yang aman ditampilkan plus error per field. Error per field ini ditampilkan langsung di bawah isian form yang bermasalah.
- Respons berpagination (`results`) maupun list biasa sama-sama bisa dibaca.
- Timeout 30 detik, dan pesan khusus kalau server tidak bisa dihubungi.

### 5. State dan penanganan event

| Keadaan / event | Penanganan |
| --- | --- |
| Memuat | indikator di tengah daftar, atau garis progres di field pakaian pada form |
| Gagal memuat | pesan error dengan tombol **Coba lagi** |
| Daftar kosong | ajakan untuk menekan "Catat kondisi" (atau pesan khusus saat filter aktif) |
| Wardrobe kosong | form memberi tahu bahwa pakaian perlu ditambahkan dulu di Wardrobe |
| Ganti kondisi di form | pratinjau rekomendasi langsung berubah |
| Simpan, ubah status, hapus | snackbar sukses atau gagal, lalu daftar dimuat ulang dari server |
| Hapus | dialog konfirmasi sebelum request dikirim |
| Validasi form | pakaian wajib dipilih, jenis kerusakan maksimal 255 karakter, error dari server ditandai di field |
| Login / keluar | halaman otomatis berpindah dan daftar dimuat ulang |

### 6. Konfigurasi dan menjalankan

Dependensi yang dipakai modul ini: `http` dan `google_fonts`. Keduanya sudah ada di `pubspec.yaml`.

Alamat server diambil dari `lib/services/api_config.dart` yang dipakai semua modul. Bawaannya server PWS (`https://zidan-fauzan-wearwise.pws.cs.ui.ac.id`), jadi APK langsung terhubung ke data yang sama dengan versi web. Untuk server lokal, ganti lewat `--dart-define`, misalnya `http://127.0.0.1:8000` (Chrome/Windows) atau `http://10.0.2.2:8000` (emulator Android):

```
flutter run -t lib/lifecycle_main.dart --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

Cara mencoba dengan backend lokal:

1. Jalankan Django: `python manage.py runserver`.
2. Tambahkan minimal satu pakaian di Wardrobe (versi web `/wardrobe/`), karena form mengambil daftar pakaian dari sana.
3. Jalankan modul:

```
flutter pub get
flutter run -d chrome -t lib/lifecycle_main.dart --dart-define=API_BASE_URL=http://127.0.0.1:8000 --web-browser-flag "--disable-web-security"
```

Catatan platform:

- **Chrome (Flutter web):** untuk pengujian lokal ke server yang tidak mengizinkan origin `localhost`, jalankan Chrome dengan `--disable-web-security`.
- **Windows:** `flutter pub get` dengan plugin membutuhkan Developer Mode aktif.
- **Android:** pastikan izin `INTERNET` ada di `AndroidManifest.xml` untuk build release.

### 7. Pengujian

```
flutter analyze
flutter test test/lifecycle_test.dart
```

`lifecycle_test.dart` memakai `MockClient` dari paket `http` sebagai backend palsu, jadi tidak perlu server. Isinya 12 test.

- **API (6):** login menyimpan token dan username; login salah menampilkan pesan dari server; daftar catatan mengirim header token dan filter; tambah catatan hanya mengirim field yang boleh ditulis; error validasi diubah menjadi pesan per field; 401 menghapus sesi.
- **Widget (6):** belum login menampilkan form login lalu daftar; kartu, jumlah catatan, dan filter rekomendasi; daftar kosong; alur Catat Kondisi dari validasi sampai catatan baru muncul; ubah status mengirim `PATCH`; hapus dengan konfirmasi mengirim `DELETE`.

### 8. Catatan dan batasan

- Form login di dalam modul hanya dipakai saat modul dijalankan mandiri (`lib/lifecycle_main.dart`). Di aplikasi utama, login ditangani layar login bersama.
- Token dari form login modul hanya disimpan di memori selama aplikasi berjalan. Di aplikasi utama, penyimpanan sesi ditangani login bersama.
- Repair guide (`/api/lifecycle/guides/`) baru ditampilkan di versi web.
- Aplikasi tidak menyimpan data catatan di perangkat, jadi tanpa koneksi daftar tidak bisa dimuat.

### 9. AI Disclosure

Saya menggunakan bantuan AI saat menghubungkan Flutter ke API Django, membuat tampilan dan pengujian, serta menyusun dokumentasi Modul 4. Saya menjalankan `flutter analyze` dan `flutter test` di laptop sendiri.  

Referensi: [Diskusi implementasi Flutter di ChatGPT](https://chatgpt.com/c/6b195508-1900-83ec-9ce5-db12c308ab08).
