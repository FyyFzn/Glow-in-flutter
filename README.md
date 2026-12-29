# Glow-in Flutter

Aplikasi Flutter (Dart) yang menjadi versi mobile dari aplikasi Laravel **Glow-in**.
Laravel adalah satu-satunya backend dan sumber kebenaran untuk tampilan, fitur,
validasi, aturan bisnis, dan hak akses. Proyek Laravel **tidak diubah** oleh
aplikasi ini.

Arsitektur:

```
Flutter  ->  REST API Laravel (/api/*, Bearer token Sanctum)  ->  Database Laravel
```

Tidak ada koneksi langsung ke MySQL, tidak ada database kedua, dan tidak ada
backend tambahan.

---

## 1. Persyaratan

| Alat | Versi |
| --- | --- |
| Flutter SDK | 3.47.x (Dart 3.13.x) |
| Android SDK | untuk build/emulator Android |
| Server Laravel Glow-in | berjalan di komputer yang sama atau di LAN |

## 2. Menjalankan Laravel (backend, read-only dari sisi Flutter)

Dari folder proyek Laravel (dijalankan oleh pemilik proyek Laravel):

```powershell
php artisan serve --host=0.0.0.0 --port=8000
```

`--host=0.0.0.0` diperlukan agar API dapat diakses dari emulator Android dan
perangkat fisik. Semua panggilan API memakai HTTP biasa (bukan HTTPS) pada
lingkungan pengembangan lokal.

## 3. Konfigurasi API (`API_BASE_URL`)

`API_BASE_URL` adalah origin server Laravel **tanpa** `/api` di akhir.

| Tempat aplikasi dijalankan | `API_BASE_URL` |
| --- | --- |
| Android Emulator | `http://10.0.2.2:8000` |
| Perangkat Android fisik | `http://<IP-LAN-komputer>:8000` (mis. `http://192.168.1.10:8000`) |
| Desktop / web di komputer yang sama | `http://127.0.0.1:8000` |

Nilai dibaca dengan urutan:

1. `--dart-define=API_BASE_URL=...` (selalu menang)
2. file lingkungan yang dibundel (`.env` bila didaftarkan di `pubspec.yaml`, jika tidak `.env.example`)

URL tidak di-hardcode di file mana pun; semuanya lewat `lib/config/app_config.dart`.

```powershell
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

Alternatif: salin `.env.example` menjadi `.env`, isi nilainya, lalu tambahkan
`- .env` pada bagian `assets:` di `pubspec.yaml`. File `.env` yang terdaftar
sebagai asset **wajib ada di disk** atau build akan gagal.

> **Catatan hosting.** `10.0.2.2` / `127.0.0.1` / IP LAN hanya untuk
> pengembangan dan pengujian lokal. Jika ketentuan TUBES mewajibkan API diakses
> lewat hosting/URL publik saat demo akhir, jalankan Laravel di hosting lalu
> berikan URL publiknya lewat `--dart-define=API_BASE_URL=https://...`.
> Aplikasi tidak menganggap localhost otomatis memenuhi syarat hosting.

## 4. Autentikasi

Login memakai **username dan password** (bukan email), sesuai aplikasi Laravel.

Laravel menyediakan endpoint token:

```
POST /api/login   body: { "username": "...", "password": "..." }
```

Respons sukses (`Api\AuthController@login`):

```json
{ "success": true, "message": "Login berhasil.",
  "data": { "user": { ... }, "token": "1|xxxx", "token_type": "Bearer" } }
```

- Token disimpan di **penyimpanan aman** (`flutter_secure_storage` → Android
  Keystore / iOS Keychain), bukan di `SharedPreferences`.
- Password tidak pernah disimpan di perangkat.
- Semua route lain memakai `Authorization: Bearer <token>` (`auth:sanctum`).
- Login dibatasi 5 percobaan/menit per username+IP oleh Laravel (HTTP 429);
  pesannya ditampilkan apa adanya.
- **Logout** hanya menghapus token dari perangkat, karena Laravel tidak punya
  route API untuk mencabut token.
- Sesi kedaluwarsa/ditolak (HTTP 401) → token dihapus dan aplikasi kembali ke
  halaman login.

## 5. Struktur project

```
lib/
  main.dart                 titik masuk, memuat konfigurasi
  app.dart                  MaterialApp, gerbang landing/login/sesi
  config/app_config.dart    API_BASE_URL, resolusi URL aset
  theme/glow_theme.dart     token desain dari CSS Laravel (warna, radius, font)
  models/                   PostItem, PostPage, GlowinUser, GlowinCategory, GlowinMessage
  services/
    api_client.dart         HTTP, header, token aman, penanganan error
    auth_service.dart       login/logout (POST /api/login)
    glowin_api.dart         seluruh panggilan endpoint Laravel
  widgets/
    app_session.dart        akun aktif + aturan role untuk UI
    glow_ui.dart            GlowCard, GlowAvatar, GlowTag, GlowFollowButton, GlowEmpty, GlowError
    post_card.dart          kartu postingan (.tweet-card)
    profile_card.dart       kartu profil (.profile-card)
    profile_edit_dialog.dart  dialog Edit Profile (dipakai profil sendiri & profil publik)
  screens/                  landing, login, main_shell, feed, explore, post_detail,
                            post_form, profile, user_profile, follows, chat,
                            notifications, management, schedule, booking
assets/fonts/               Inter (400/500/600/700/800), sama dengan Laravel
docs/AUDIT_PEMETAAN.md      audit Laravel → Flutter + pemetaan halaman + kendala
tool/integration_check.dart uji integrasi ke server Laravel yang berjalan
test/                       unit test + widget test (mock HTTP)
```

## 6. Fitur dan role

Aplikasi hanya menampilkan aksi yang diizinkan Laravel; server tetap yang
memutuskan.

| Aksi | postinger | spesialis | admin |
| --- | --- | --- | --- |
| Membuat postingan (`POST /api/posts`) | ya | tidak | tidak |
| Mengubah/menghapus postingan | pemilik | tidak | tidak |
| Reaksi (`POST/PUT/DELETE /api/posts/{id}/like`) | tidak | ya | tidak |
| Komentar: tulis | ya | ya | ya |
| Komentar: hapus | milik sendiri | milik sendiri | semua |
| Kategori: tambah/ubah/hapus | tidak | tidak | ya |
| Jadwal: buat/ubah/hapus | tidak | ya | tidak |
| Booking: buat | ya | tidak | tidak |
| Booking: ubah status/hapus | tidak | ya | ya |

Halaman dan alur (menu drawer mengikuti `partials/sidebar.blade.php` per role):

- **Landing** (`/`) → tombol Masuk → **Login** (`/login`).
- **Postinger** — menu: Home, Explore, Notifications, Messages, My Bookings,
  Profile + tombol **Post**.
  - **Home**: tab **For you** / **Following**, kartu postingan dengan pill Follow,
    menu Edit/Delete untuk pemilik, aksi reaksi & komentar, muat halaman
    berikutnya saat digulir.
  - **Explore**: pencarian + `GridView.builder` postingan (mengambil halaman
    berulang sampai ≥ 20 data).
  - **Detail postingan**: kartu postingan + komentar (tulis, hapus dengan
    konfirmasi).
  - **Form postingan** (`Create Post` / `Edit Post`): header akun + dropdown
    **🌐 Public / 🕵️ Anonim**, konten, kategori, URL gambar + pratinjau,
    tombol Cancel / Post (Update Post).
  - **My Bookings**: buat booking dari ID jadwal, ubah status, hapus.
- **Spesialis** — menu: Schedule, Bookings, Chat, Notifications, Profile.
  - **Schedule**: buat/ubah/hapus jadwal (ID dimasukkan manual, lihat §9).
  - **Bookings**: ubah status (confirmed/completed/canceled) & hapus booking.
- **Admin** — menu: Kelola (tab Kategori, Booking, Pesan), Notifications, Profile.
  - **Kategori**: daftar, tambah, ubah, hapus (`GET/POST/PUT/DELETE /api/categories`). API Laravel belum punya `GET /api/categories/{id}`, jadi tidak ada halaman detail.
- **Profil** (`Profile`): sampul, avatar (unggah/hapus), Edit Profile, statistik
  Following/Followers yang bisa diketuk, postingan sendiri, keluar, hapus akun.
- **Profil pengguna lain** (`Profile`): tombol **Edit Profile** bila akun sendiri,
  pill Follow/Following untuk akun lain, statistik bisa diketuk, daftar postingan
  dengan keadaan kosong `No posts yet.`.
- **Followers & Following**: daftar, tambah pengikut/mengikuti, detail relasi (`GET /api/followers/{id}` / `/api/following/{id}`), ubah, dan hapus dengan konfirmasi (`GET/POST/PUT/DELETE /api/followers` dan `/api/following`).
- **Messages / Chat**: pencarian kontak (`Search chats...`), daftar kontak,
  percakapan dengan waktu pesan, kirim pesan. Ketuk pesan untuk membuka detail
  (`GET /api/messages/{id}`), lalu edit atau hapus pesan milik sendiri.
- **Notifications**: daftar, tandai semua dibaca saat halaman dibuka (sama
  seperti Blade), buka postingan terkait, hapus dengan konfirmasi.

## 7. Endpoint API yang digunakan

Semua memakai `Authorization: Bearer <token>` dan `Accept: application/json`.

| Resource | Baca | Tambah | Ubah | Hapus |
| --- | --- | --- | --- | --- |
| Login | – | `POST /api/login` | – | – |
| Akun | `GET /api/user` | – | – | – |
| Profil | `GET /api/profile` | – | `PUT /api/profile` | `DELETE /api/profile` (butuh password) |
| Avatar | – | `POST /api/profile/avatar` (multipart, field `avatar`) | – | `DELETE /api/profile/avatar` |
| Profil pengguna lain | `GET /api/users/{username}` | – | – | – |
| Followers | `GET /api/followers`, `GET /api/followers/{id}`, `GET /api/profile/followers` | `POST /api/followers` | `PUT/PATCH /api/followers/{id}` | `DELETE /api/followers/{id}`, `DELETE /api/users/{id}/follower` |
| Following | `GET /api/following`, `GET /api/following/{id}`, `GET /api/profile/following` | `POST /api/following`, `POST /api/users/{id}/follow` | `PUT/PATCH /api/following/{id}` | `DELETE /api/following/{id}`, `DELETE /api/users/{id}/follow` |
| Status follow | `GET /api/users/{id}/follow/status` | – | – | – |
| Postingan | `GET /api/posts` (paginate 15), `GET /api/posts/{id}` | `POST /api/posts` | `PUT /api/posts/{id}` | `DELETE /api/posts/{id}` |
| Komentar | `GET /api/posts/{id}/comments?post_id={id}` | `POST /api/posts/{id}/comments` | – | `DELETE /api/comments/{id}` |
| Reaksi | – | `POST /api/posts/{id}/like` | `PUT /api/posts/{id}/like` | `DELETE /api/posts/{id}/like` |
| Kategori | `GET /api/categories` | `POST /api/categories` | `PUT /api/categories/{id}` | `DELETE /api/categories/{id}` |
| Kontak | `GET /api/chat-users` | – | – | – |
| Pesan | `GET /api/messages?user_id={id}`, `GET /api/messages/{id}` | `POST /api/messages` | `PUT /api/messages/{id}` | `DELETE /api/messages/{id}` |
| Jadwal | – | `POST /api/schedules` | `PUT /api/schedules/{id}` | `DELETE /api/schedules/{id}` |
| Booking | – | `POST /api/bookings` | `PUT /api/bookings/{id}` | `DELETE /api/bookings/{id}` |
| Notifikasi | `GET /api/notifications`, `GET /api/notifications/realtime` | – | `PUT /api/notifications/read`, `PUT /api/notifications/{id}/read` | `DELETE /api/notifications/{id}` |

## 8. Pengujian

### 8.1 Analyzer dan test otomatis (mock, tanpa server Laravel)

```powershell
dart analyze lib test tool
flutter test --no-pub
```

Test memakai `MockClient` (HTTP tiruan) dan `FlutterSecureStorage.setMockInitialValues`.
Cakupan:

- `test/api_client_test.dart` — header Bearer, 401 menghapus token, 403/404/422/500,
  redirect 3xx dari middleware role, pesan validasi Laravel.
- `test/auth_service_test.dart` — `POST /api/login` (body, penyimpanan token),
  login gagal 422, respons tanpa token, logout.
- `test/glowin_api_test.dart` — bentuk request tiap endpoint (post_id komentar,
  jadwal, booking, profil, avatar, follow).
- `test/models_test.dart` — parsing paginator, relasi, akun anonim.
- `test/app_session_test.dart` — matriks hak akses per role.
- `test/screens_test.dart` — `ListView.builder` di feed, filter akun `dummy_*`,
  keadaan error + tombol coba lagi, `GridView.builder` Explore dengan >= 20 data.
- `test/screens_sync_test.dart` — pencarian kontak Chat, tombol **Edit Profile**
  pada profil sendiri, keadaan kosong `No posts yet.`, pill Follow pada profil
  akun lain.
- `test/follows_crud_test.dart` — layar Followers: tambah relasi, detail relasi
  (`GET /api/followers/{id}`), ubah, dan hapus dengan konfirmasi.
- `test/widget_test.dart` — alur landing → login → validasi form.

Jumlah test saat ini: **63 test, semuanya lulus** (mock HTTP).

**Test mock tidak membuktikan integrasi backend.** Untuk itu gunakan 8.2.

### 8.2 Uji integrasi ke Laravel nyata

```powershell
# hanya 401 dan validasi login (tanpa token)
dart run tool/integration_check.dart http://127.0.0.1:8000
```

Untuk menguji endpoint terautentikasi, buat token Sanctum di server Laravel
(milik proyek Laravel) lalu simpan ke file `D:\Glow-in-flutter\.test_token`
(satu baris, file ini diabaikan Git):

```powershell
php artisan tinker
>>> echo App\Models\User::where('username','postinger')->first()->createToken('flutter-test')->plainTextToken;
```

```powershell
dart run tool/integration_check.dart http://127.0.0.1:8000
```

Skrip memeriksa: 401 tanpa token, 422 login salah, `/api/user`, `/api/posts`
(pagination), `/api/posts/{id}`, `/api/categories`, `/api/notifications`,
`/api/chat-users`, dan penolakan aksi admin untuk akun non-admin. Skrip ini
**tidak menulis data apa pun**.

### 8.3 Build Android

```powershell
flutter build apk --debug
```

**Status:** belum berhasil di mesin pengembangan ini karena masalah toolchain
Gradle/AGP, bukan kode aplikasi (`dart analyze` bersih dan seluruh test lulus):

- `android/settings.gradle.kts` memakai AGP `9.1.0` + Gradle `9.3.1`, sedangkan
  plugin Gradle Flutter 3.47 masih memakai DSL lama.
- Kegagalan yang muncul: `Could not read workspace metadata ... metadata.bin`
  (cache transform Gradle rusak — hapus direktori cache terkait) lalu
  `com/google/common/collect/EvictingQueue` (Guava yang dipakai plugin Gradle
  Flutter tidak ada di Gradle 9.3.1).

Perbaikan yang disarankan (hanya di sisi Flutter, tidak menyentuh Laravel):
turunkan AGP ke versi yang didukung Flutter (mis. `com.android.application`
`8.7.x` dan Gradle `8.9`/`8.11`), atau perbarui Flutter ke versi yang mendukung
AGP 9. Setelah itu `flutter build apk --debug` dapat dijalankan ulang.

## 9. Keterbatasan (berasal dari backend, tidak diakali di Flutter)

Laravel tidak boleh diubah, sehingga halaman yang hanya punya route web
berbasis session/CSRF tidak dapat dipanggil dengan Bearer token:

- **Leaderboard** (`GET /leaderboard`, `/api/leaderboard`) — hanya web.
- **Dashboard admin & laporan admin** (`/admin/dashboard`, `/admin/reports`,
  update/hapus laporan) — hanya web.
- **Dashboard spesialis** (`/spesialis/dashboard`) — hanya web.
- **Daftar jadwal & booking** — API hanya menyediakan POST/PUT/DELETE, tidak
  ada `GET`. Karena itu ID jadwal/booking harus dimasukkan manual.
- **Daftar spesialis** (`/specialists`) dan **My Bookings** — hanya web.
- **Kirim laporan** (`POST /report`) — hanya web.
- **Ubah komentar** (`PUT /api/comments/{id}`) — hanya route web.
- **Detail kategori** — API hanya menyediakan `GET /api/categories` (daftar),
  tidak ada `GET /api/categories/{id}`.
- **Ganti password** (`PUT /password`) — hanya web.
- **Register** (`/register`) — hanya web; tombol "Buat akun" tidak ditampilkan.
- **Feed Following** — `GET /api/posts` tidak punya parameter filter, jadi tab
  Following menyaring di sisi aplikasi memakai `GET /api/profile/following`.
- **Filter akun `dummy_*`** — Laravel menyaringnya di `HomeController`; API
  mengembalikan semua, jadi feed menyaring di sisi aplikasi (Explore tetap
  menampilkan semua seperti Laravel).
- **Status reaksi awal** — daftar postingan tidak memuat status reaksi akun,
  jadi ikon reaksi baru berubah setelah ditekan.
- **Realtime notifikasi** — Laravel melakukan polling 15 detik; aplikasi
  memuat notifikasi saat layar dibuka.
- **Logout** tidak mencabut token di server (tidak ada route API).

Perbedaan tampilan yang disengaja:

- **Explore** memakai `GridView.builder` (ketentuan TUBES) meskipun Laravel
  menampilkan Explore sebagai daftar kartu. Gaya kartu (avatar, nama, tag
  kategori, isi, gambar, aksi) tetap mengikuti Laravel.
- **Navigasi** memakai drawer yang meniru sidebar Laravel (logo, menu per role,
  tombol Post, kartu user), bukan sidebar tetap seperti di desktop.

## 10. Bantuan AI

Implementasi ini diselesaikan dengan bantuan AI untuk sinkronisasi API dan
penyamaran tampilan terhadap proyek Laravel.

## 11. Kesesuaian dengan Ketentuan TUBES DPPB

Acuan: `Ketentuan Tugas Besar Pemrograman Perangkat Bergerak` (16 Desember 2026).
Catatan: sesuai arahan kelompok, aplikasi dijalankan dengan API Laravel **lokal**
(`--dart-define=API_BASE_URL=...` / `.env`), bukan URL publik seperti tertulis
di PDF. Ini menyimpang dari syarat hosting PDF dan perlu dikonfirmasi ke dosen.

| Ketentuan PDF | Status | Bukti / catatan |
|---|---|---|
| Flutter, minimal 4 halaman | Terpenuhi | 15 layar di `lib/screens/` |
| `ListView.builder`/`separated` + `GridView.builder` | Terpenuhi | `feed_screen.dart`, `chat_screen.dart`, `follows_screen.dart`, `management_screen.dart`, `explore_screen.dart` |
| Minimal 20 item dari API | Terpenuhi di kode, belum diuji ke server nyata | `explore_screen.dart` mengambil halaman berulang sampai ≥ 20; test mock |
| REST API + package `http` | Terpenuhi | `lib/services/api_client.dart`, `lib/services/glowin_api.dart` |
| Login + token aman + Bearer + logout | Terpenuhi di kode | `auth_service.dart`, `api_client.dart`, `flutter_secure_storage` |
| CRUD 3 resource per anggota (12 total) | **BELUM** | Kode Flutter + API Laravel baru punya CRUD lengkap untuk 5 resource (lihat §11.1). Folder Laravel read-only. |
| `AlertDialog`, `SnackBar`, loading, error/empty | Terpenuhi | `glow_ui.dart` dan layar terkait |
| Struktur `models/`, `services/`, `screens/`, `widgets/` | Terpenuhi | lihat §5 |
| Build APK | Belum | lihat §8.3 |
| README: URL API, akun uji, cara menjalankan, pembagian tugas | Belum lengkap | akun uji dan pembagian ada di §11.2–§11.3 |

### 11.1 Resource CRUD yang tersedia lewat API Laravel (read-only)

| Resource | GET daftar | GET detail | POST | PUT/PATCH | DELETE | Halaman/form Flutter |
|---|---|---|---|---|---|---|
| Postingan | ✅ | ✅ | ✅ | ✅ | ✅ | `feed_screen.dart`, `explore_screen.dart`, `post_detail_screen.dart`, `post_form_screen.dart` |
| Kategori | ✅ | ❌ tidak ada di API | ✅ | ✅ | ✅ | `management_screen.dart` (`_CategoryManager`) |
| Pesan | ✅ | ✅ | ✅ | ✅ | ✅ | `chat_screen.dart`, `management_screen.dart` (`_MessageManager`) |
| Followers | ✅ | ✅ | ✅ | ✅ | ✅ | `follows_screen.dart` |
| Following | ✅ | ✅ | ✅ | ✅ | ✅ | `follows_screen.dart` |

Catatan: Kategori tidak punya `GET /api/categories/{id}` di Laravel (route web admin
juga tidak menyediakan `show`). Jika dosen mewajibkan GET detail untuk semua
resource, Kategori belum memenuhi sampai endpoint Laravel ditambah.

Resource lain yang belum bisa CRUD penuh lewat token Laravel:

- **Komentar**: GET daftar/detail, POST, PUT (mobile), DELETE; full CRUD tersedia lewat endpoint mobile.
- **Profil/Akun**: lihat/edit/avatar/hapus akun; tidak ada GET daftar profil.
- **Notifikasi**: GET daftar, update read, DELETE; tidak ada POST/detail.
- **Jadwal & Booking**: POST/PUT/DELETE plus GET daftar lewat endpoint mobile; full CRUD tersedia lewat gabungan endpoint lama dan mobile.
- **Reaksi/Like**: POST/PUT/DELETE; tidak ada GET.

### 11.2 Pembagian CRUD empat anggota (mengikuti catatan Laravel)

> **Target PDF: 12 resource (4 anggota × 3). Status di kodingan: 8 dari 12
> resource CRUD lengkap** (Postingan, Pesan, Followers, Following, Kategori tanpa
> GET detail, Jadwal, Booking, Komentar). 4 resource lain bertanda ❌
> belum lengkap karena API Laravel tidak punya endpoint-nya (lihat §11.1).
> Pembagian mengikuti catatan kelompok:
> - Profile, Followers & Following — Anggota 1 (isi nama kamu)
> - Comment — Rafi
> - Postingan — Alvin
> - Endpoint Spesialis/Admin/Postinger — Dzaky
> Ganti placeholder "Anggota 1 (isi nama kamu)" dengan nama kamu.

| Anggota / Pemilik | Resource CRUD 1 | Resource CRUD 2 | Resource CRUD 3 | File implementasi |
|---|---|---|---|---|
| Kamu (isi nama kamu) | Profil/Akun | Followers | Following | `profile_screen.dart`, `user_profile_screen.dart`, `profile_edit_dialog.dart`, `profile_card.dart`, `follows_screen.dart`, `glowin_api.dart`, `user_profile.dart` |
| Rafi | Komentar | Notifikasi | Avatar | `post_detail_screen.dart`, `notifications_screen.dart`, `profile_screen.dart`, `glowin_api.dart` |
| Alvin | Postingan | Kategori | Reaksi/Like | `feed_screen.dart`, `explore_screen.dart`, `post_form_screen.dart`, `post_card.dart`, `management_screen.dart`, `glowin_api.dart`, `post.dart`, `category.dart` |
| Dzaky | Pesan | Jadwal | Booking | `chat_screen.dart`, `management_screen.dart`, `schedule_screen.dart`, `booking_screen.dart`, `my_bookings_screen.dart`, `glowin_api.dart`, `message.dart` |

