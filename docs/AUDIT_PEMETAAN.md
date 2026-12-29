# Audit & Pemetaan Laravel → Flutter (TUBES DPPB)

Tanggal: 29 Desember 2026
Sumber kebenaran: `D:\glow-in-laravel` (READ-ONLY, tidak diubah)
Target: `D:\Glow-in-flutter`

---

## 1. Ringkasan audit

### 1.1 Laravel (source of truth)

- Framework: Laravel 11/12 + Sanctum, PHP 8.5, 3 role: `postinger`, `spesialis`, `admin`.
- **Login API tersedia**: `POST /api/login` (`Api\AuthController@login`) menerbitkan
  token Sanctum (`Bearer`) dari `username` + `password`, dengan rate limit
  5 percobaan/menit per username+IP (HTTP 429). Jadi autentikasi token **bukan**
  kendala — tidak perlu session/CSRF dan tidak perlu mengubah Laravel.
- Total route: web + api. `routes/api.php` berisi seluruh endpoint JSON yang
  dipakai Flutter; `routes/web.php` berisi halaman Blade (session) + beberapa
  endpoint JSON yang **hanya** bisa diakses lewat session (`/api/notifications`,
  `/api/leaderboard`, `/api/images`, `/api/users`).
- Middleware role: `role:postinger` (CRUD post), `role:spesialis` (reaksi/like),
  `role:admin` (CRUD kategori). Route lain cukup `auth:sanctum`.
- Database berisi data nyata: 21 posts, 20 comments, 27 likes, 3 categories,
  12 messages, 27 notifications, 7 schedules, 6 bookings, 9 follows.
  Akun contoh: `postinger`, `spesialis`, `admin`, `dinda`, `bima`, `citra`,
  `raka`, `tania`, plus 12 akun `dummy_*` (disembunyikan dari Home oleh Laravel).

### 1.2 Flutter

- Flutter 3.47.5 / Dart 3.13.4, arsitektur modular:
  `models/` (5), `services/` (3), `screens/` (14), `widgets/` (4), `theme/`,
  `config/`, `tool/integration_check.dart`, `test/` (8 file).
- `dart analyze lib test tool` → **No issues found**.
- `flutter test --no-pub` → **46 test lulus** (mock HTTP, tanpa server).
- Tidak ada URL API hardcode (hanya `lib/config/app_config.dart` + `--dart-define`).
- Token disimpan di `flutter_secure_storage`; password tidak pernah disimpan.
- 401 → token dihapus → kembali ke login; 403/404/422/429/500 ditangani;
  kegagalan koneksi → pesan error + tombol coba lagi.

---

## 2. Pemetaan halaman Laravel → Flutter

| # | Laravel (route / Blade) | Role | Flutter | Endpoint API | Status |
|---|---|---|---|---|---|
| 1 | `/` landing (`landing.blade.php`) | publik | `landing_screen.dart` | – | ✅ |
| 2 | `/login` (`auth/login.blade.php`) | publik | `login_screen.dart` | `POST /api/login` | ✅ |
| 3 | `/home?feed=foryou\|following` (`home.blade.php`) | semua auth | `feed_screen.dart` | `GET /api/posts`, `GET /api/profile/following` | ✅ |
| 4 | `/explore` (`explore.blade.php`) | semua auth | `explore_screen.dart` (`GridView.builder`) | `GET /api/posts` (multi-halaman sampai ≥20) | ✅ |
| 5 | `/posts/{post}` (`comments/detail.blade.php`) | semua auth | `post_detail_screen.dart` | `GET /api/posts/{id}`, `GET/POST /api/posts/{id}/comments`, `DELETE /api/comments/{id}` | ✅ |
| 6 | `/posts/create` (`posts/create.blade.php`) | postinger | `post_form_screen.dart` | `POST /api/posts` | ✅ |
| 7 | `/posts/{post}/edit` (`posts/edit.blade.php`) | postinger | `post_form_screen.dart` (mode edit) | `PUT /api/posts/{id}` | ✅ |
| 8 | hapus post (`partials/post-menu.blade.php`) | postinger | `post_card.dart` / `post_detail_screen.dart` | `DELETE /api/posts/{id}` | ✅ |
| 9 | reaksi/like (`feed-scripts.blade.php`) | postinger, spesialis (web) / spesialis (API) | `post_card.dart` | `POST/PUT/DELETE /api/posts/{id}/like` | ✅ (API: khusus spesialis) |
| 10 | `/u/{username}` (`profile/show.blade.php`) | semua auth | `user_profile_screen.dart` | `GET /api/users/{username}`, `GET /api/users/{id}/follow/status`, `POST/DELETE /api/users/{id}/follow` | ✅ |
| 11 | `/profile` edit (`profile/edit.blade.php`) | semua auth | `profile_screen.dart` | `GET/PUT /api/profile`, `POST/DELETE /api/profile/avatar` | ✅ |
| 12 | ganti password (`partials/update-password-form.blade.php`) | semua auth | – | tidak ada endpoint API (web-only `PUT /password`) | ❌ kendala backend |
| 13 | hapus akun (`partials/delete-user-form.blade.php`) | semua auth | `profile_screen.dart` | `DELETE /api/profile` (butuh password) | ✅ |
| 14 | `/followers` (`follows/index.blade.php`) | semua auth | `follows_screen.dart` | `GET /api/profile/followers`, `DELETE /api/users/{id}/follower` | ✅ |
| 15 | `/following` (`follows/index.blade.php`) | semua auth | `follows_screen.dart` | `GET /api/profile/following`, `DELETE /api/users/{id}/follow` | ✅ |
| 16 | `/chat` (`chat/index.blade.php`) | semua auth | `chat_screen.dart` | `GET /api/chat-users`, `GET/POST/PUT/DELETE /api/messages` | ✅ |
| 17 | `/notifications` (`notifications/index.blade.php`) | semua auth | `notifications_screen.dart` | `GET /api/notifications`, `/realtime`, `PUT .../read`, `DELETE /api/notifications/{id}` | ✅ |
| 18 | `/leaderboard` (`leaderboard/index.blade.php`) | semua auth | – | `/api/leaderboard` hanya ada di grup `web` (session), tidak bisa Bearer | ❌ kendala backend |
| 19 | `/report` (`report/create.blade.php`) | semua auth | – | hanya route web `POST /report` | ❌ kendala backend |
| 20 | `/specialists` (`specialists/index.blade.php`) | postinger | – | hanya web | ❌ kendala backend |
| 21 | `/my-bookings` (`my-bookings.blade.php`) | postinger | `booking_screen.dart` (input ID manual) | `POST/PUT/DELETE /api/bookings` (tidak ada GET) | ⚠️ sebagian |
| 22 | `/spesialis/dashboard` | spesialis | – | hanya web | ❌ kendala backend |
| 23 | `/spesialis/schedule` (`spesialis/schedule.blade.php`) | spesialis | `schedule_screen.dart` (input ID manual) | `POST/PUT/DELETE /api/schedules` (tidak ada GET) | ⚠️ sebagian |
| 24 | `/spesialis/bookings` (`spesialis/bookings.blade.php`) | spesialis | `booking_screen.dart` (input ID manual) | `PUT/DELETE /api/bookings` (tidak ada GET) | ⚠️ sebagian |
| 25 | `/admin/dashboard` | admin | – | hanya web | ❌ kendala backend |
| 26 | `/admin/reports` | admin | – | hanya web | ❌ kendala backend |
| 27 | `/admin/categories` (`admin/categories/index.blade.php`) | admin | `management_screen.dart` tab Kategori | `GET/POST/PUT/DELETE /api/categories` | ✅ |
| 28 | `/register` (`auth/register.blade.php`) | publik | – (sengaja tidak ditampilkan) | hanya web | ❌ by design |
| 29 | `/jaki/messages`, `/jaki/schedules`, `/jaki/bookings` | semua auth | `chat_screen.dart`, `schedule_screen.dart`, `booking_screen.dart` | `/api/messages`, `/api/schedules`, `/api/bookings` | ⚠️ sebagian (tanpa GET list) |

Legenda: ✅ = terhubung API & berfungsi · ⚠️ = sebagian (API tidak punya GET) ·
❌ = tidak dapat dibuat tanpa mengubah Laravel.

---

## 3. Resource CRUD yang terhubung ke backend

| Resource | Create | Read | Update | Delete | Role | Status |
|---|---|---|---|---|---|---|
| Postingan | `POST /api/posts` | `GET /api/posts`, `/api/posts/{id}` | `PUT /api/posts/{id}` | `DELETE /api/posts/{id}` | postinger (pemilik/admin) | ✅ CRUD penuh |
| Kategori | `POST /api/categories` | `GET /api/categories` | `PUT /api/categories/{id}` | `DELETE /api/categories/{id}` | admin | ✅ CRUD penuh |
| Pesan | `POST /api/messages` | `GET /api/messages?user_id=` | `PUT /api/messages/{id}` | `DELETE /api/messages/{id}` | semua auth | ✅ CRUD penuh |
| Komentar | `POST /api/posts/{id}/comments` | `GET /api/posts/{id}/comments` | – (web-only) | `DELETE /api/comments/{id}` | semua auth | ⚠️ C/R/D |
| Notifikasi | – | `GET /api/notifications` | `PUT /api/notifications/{id}/read` | `DELETE /api/notifications/{id}` | semua auth | ⚠️ R/U/D |
| Profil | – | `GET /api/profile` | `PUT /api/profile`, avatar | `DELETE /api/profile` (akun) | semua auth | ⚠️ R/U/D |
| Follow | `POST /api/users/{id}/follow` | `GET .../follow/status`, followers, following | – | `DELETE .../follow`, `/follower` | semua auth | ⚠️ C/R/D |
| Reaksi | `POST /api/posts/{id}/like` | – | `PUT /api/posts/{id}/like` | `DELETE /api/posts/{id}/like` | spesialis | ⚠️ C/U/D |
| Jadwal | `POST /api/schedules` | – (tidak ada GET) | `PUT /api/schedules/{id}` | `DELETE /api/schedules/{id}` | spesialis | ⚠️ tanpa list |
| Booking | `POST /api/bookings` | – (tidak ada GET) | `PUT /api/bookings/{id}` | `DELETE /api/bookings/{id}` | postinger/spesialis/admin | ⚠️ tanpa list |

**Minimal 3 resource CRUD penuh terpenuhi**: Postingan, Kategori, Pesan.

---

## 4. Checklist ketentuan TUBES DPPB

| Ketentuan | Status | Bukti |
|---|---|---|
| A. Dart + ≥4 halaman | ✅ | 14 screen |
| A. Struktur modular | ✅ | models/services/screens/widgets/theme/config |
| B. REST API Laravel sebagai sumber data | ✅ | `lib/services/glowin_api.dart` |
| B. `ListView.builder` | ✅ | feed, komentar, chat, notifikasi, follows, profil |
| B. `GridView.builder` | ✅ | `explore_screen.dart` |
| B. ≥20 data dari API | ✅ (mock) / ⚠️ perlu uji nyata | Explore ambil halaman berulang sampai ≥20; DB punya 21 post |
| B. Loading / kosong / error | ✅ | `GlowError`, `GlowEmpty`, `CircularProgressIndicator` |
| C. CRUD ≥3 resource ke backend | ✅ | Post, Kategori, Pesan |
| D. Navigasi + kirim data antarhalaman | ✅ | `Navigator.push` + argumen |
| D. `AlertDialog` konfirmasi | ✅ | feed, detail, follows, notifikasi, kelola, booking |
| D. `SnackBar` feedback | ✅ | semua aksi simpan/hapus/gagal |
| E. Loading saat kirim data | ✅ | `_isSaving` di form |
| E. Tangani 401/403/404/422/500 | ✅ | `api_client.dart` |
| E. Token kedaluwarsa → login | ✅ | 401 → hapus token → `app.dart` |
| E. Tidak crash saat API gagal | ✅ | `ApiException` ditangkap di semua screen |
| F. README (instalasi, konfigurasi, struktur, fitur, endpoint, uji, kendala) | ✅ | `README.md` |
| Keamanan: token aman, tanpa password | ✅ | `flutter_secure_storage` |
| Keamanan: role dicek backend | ✅ | UI hanya menyembunyikan; server tetap memutuskan |
| Uji: analyze, unit, widget | ✅ | 0 issue, 46 test lulus |
| Uji: integrasi API nyata | ⚠️ belum | butuh kredensial akun uji |
| Uji: build Android | ⏳ ditunda sesuai arahan | – |

---

## 5. Temuan / celah yang perlu ditindaklanjuti

1. **Kredensial uji** — password akun `postinger`/`spesialis`/`admin` bukan
   `password`. Diperlukan untuk uji integrasi nyata (atau izin membuat token
   Sanctum lewat tinker).
2. **Menu per role belum persis seperti sidebar Laravel**
   (`resources/views/partials/sidebar.blade.php`):
   - postinger: Laravel = Home, Explore, Notifications, Messages, **Leaderboard**,
     My Bookings, Profile + tombol Post → Flutter belum ada Leaderboard.
   - spesialis: Laravel = **Dashboard**, Schedule, Bookings, Chat → Flutter =
     Schedule, Bookings, Messages, Notifications, Profile (tanpa Dashboard).
   - admin: Laravel = **Dashboard**, **Reports** → Flutter = "Kelola"
     (Kategori/Booking/Pesan), Messages, Notifications, Profile.
3. **Tombol "Report"** ada di `profile/show.blade.php` dan `comments/detail.blade.php`
   (Laravel), belum ada di Flutter — endpoint hanya web.
4. **Dashboard admin & spesialis** dan **halaman Reports admin** hanya web.
5. **Leaderboard** hanya web (`/api/leaderboard` ada di grup session).
6. **Daftar jadwal/booking/spesialis** tidak punya endpoint GET di API.
7. **Ganti password** hanya web.

---

## 6. Rencana implementasi (hanya di Flutter)

1. Uji integrasi nyata ke `http://127.0.0.1:8000` (login → token → seluruh
   endpoint GET; uji CRUD pada data uji milik sendiri; uji 401/403/422).
2. Sesuaikan navigasi role dengan sidebar Laravel sejauh data API memungkinkan
   (mis. tambah entri Leaderboard/Report hanya jika endpoint tersedia).
3. Perbarui `README.md`: status autentikasi token Sanctum, pemetaan halaman,
   daftar kendala backend yang terverifikasi, hasil uji.
4. Rapikan tampilan halaman yang belum sepadan dengan Blade (spacing, ikon,
   label) tanpa membuat fitur baru.
5. Jalankan ulang `dart analyze` + `flutter test`, lalu verifikasi ulang
   snapshot Laravel tidak berubah.

---

## 7. Pembaruan setelah audit lanjutan

- **CRUD Followers & Following** ditambahkan di Flutter memakai endpoint Laravel
  yang sudah ada: `GET/POST/PUT/DELETE /api/followers`,
  `GET/POST/PUT/DELETE /api/following`, dan `GET /{id}` untuk detail. Layar:
  `lib/screens/follows_screen.dart`; service: `lib/services/glowin_api.dart`.
- **Detail Pesan** ditambahkan: `GET /api/messages/{id}` di service dan tombol
  detail/edit/hapus pesan sendiri di `lib/screens/chat_screen.dart`.
- **Status CRUD aktual**: Postingan, Pesan, Followers, Following memiliki
  dukungan CRUD (API + UI). Kategori belum punya `GET /api/categories/{id}`;
  Komentar belum punya update; Notifikasi belum punya create; Jadwal/Booking
  belum punya GET list/detail; Profil belum punya daftar.
- **Klarifikasi klaim lama**: pernyataan "3 resource CRUD penuh (Postingan,
  Kategori, Pesan)" sebelumnya tidak akurat; Kategori tidak memiliki endpoint
  detail.
- **Hasil uji terakhir**: `dart analyze` → No issues found;
  `flutter test --no-pub` → 63 test lulus (mock HTTP).
- **Belum selesai**: uji integrasi ke Laravel nyata (server/token belum ada),
  build APK Android, dan pemenuhan 12 resource CRUD untuk 4 anggota.
- **Keputusan kelompok**: folder Laravel tetap read-only. Akibatnya hanya 5
  resource yang bisa CRUD lengkap lewat API token Laravel (Postingan, Kategori
  tanpa GET detail, Pesan, Followers, Following); 7 resource lain membutuhkan
  endpoint Laravel tambahan. Ketentuan PDF (12 resource) belum terpenuhi.
