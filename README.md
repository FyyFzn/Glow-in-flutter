# Glowin Flutter

Aplikasi Flutter Glowin yang meniru alur feed dan identitas visual dari proyek Laravel. Source Laravel hanya digunakan sebagai referensi; aplikasi ini mengonsumsi API dan tidak mengubah proyek Laravel.

## Menjalankan

Pastikan Android SDK dan emulator/perangkat Android tersedia, lalu jalankan dari folder proyek ini:

```powershell
flutter pub get
flutter run --dart-define=API_BASE_URL=https://HOST-API-PUBLIK
```

`API_BASE_URL` adalah origin server Laravel, tanpa `/api` di akhir. Jangan gunakan nilai `http://localhost:8000` dari `.env.example` untuk demo emulator/pengumpulan; berikan URL publik HTTPS yang benar. Jika jalur login JSON token di server berbeda, tambahkan `--dart-define=API_LOGIN_PATH=/api/jalur-login`.

## Fitur aplikasi

- Login menggunakan username/password, menyimpan token, dan mengirim `Authorization: Bearer ...` pada request API.
- Feed `ListView` menggunakan pagination dari `GET /api/posts`.
- Explore `GridView` mengambil halaman API berikutnya sampai ada 20 item atau seluruh data API habis; tidak menggunakan data dummy.
- Detail, tambah, ubah, dan hapus postingan.
- CRUD kategori untuk akun dengan role admin.
- CRUD pesan; buka percakapan dengan memasukkan ID pengguna, sesuai parameter `user_id` pada API Laravel.
- Navigasi Beranda, Explore, Kelola, dan Akun; logout menghapus token lokal.

## Pemetaan endpoint Laravel

Semua endpoint di bawah memakai middleware `auth:sanctum`:

| Resource | Baca | Tambah | Ubah | Hapus | Akses |
| --- | --- | --- | --- | --- | --- |
| Posts | `GET /api/posts`, `GET /api/posts/{id}` | `POST /api/posts` | `PUT /api/posts/{id}` | `DELETE /api/posts/{id}` | Baca semua role login; mutasi role `postinger` dan pemilik/admin sesuai controller |
| Categories | `GET /api/categories` | `POST /api/categories` | `PUT /api/categories/{id}` | `DELETE /api/categories/{id}` | Baca semua role login; mutasi role `admin` |
| Messages | `GET /api/messages?user_id={id}` | `POST /api/messages` | `PUT /api/messages/{id}` | `DELETE /api/messages/{id}` | Semua role login; perubahan/hapus mengikuti aturan pengirim/penerima |

## Keterbatasan yang ditemukan

Source Laravel yang tersedia belum memiliki endpoint login API yang menerbitkan token. `POST /login` di `routes/auth.php` adalah login web berbasis session dan tidak menghasilkan Bearer token; `routes/api.php` mengharuskan `auth:sanctum`. Aplikasi mengharapkan endpoint login JSON configurable (default `/api/login`) dengan request `username` dan `password`, dan respons berisi `token`, `access_token`, atau `plainTextToken` (bisa berada di dalam `data`). Tanpa endpoint/token yang kompatibel, CRUD tidak dapat diautentikasi.

`.env.example` Laravel hanya memuat `APP_URL=http://localhost:8000`; tidak ada URL publik yang dapat dipastikan dari source. URL tersebut sengaja tidak dijadikan default aplikasi.