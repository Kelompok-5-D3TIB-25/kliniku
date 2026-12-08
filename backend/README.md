# KLINIKU — Backend API

Sistem backend antarmuka pemrograman aplikasi (RESTful API) untuk layanan klinik kesehatan **KLINIKU**. Repositori ini didedikasikan secara eksklusif untuk backend layanan dan pengelolaan data.

## Fitur Utama Backend

- **Pendaftaran Pasien Otomatis**:
  - Validasi 16 digit NIK & pengecekan duplikasi realtime.
  - Auto-ekstraksi jenis kelamin & tanggal lahir dari NIK.
  - Penomoran User ID (`USR-PAS-XXXX`) dan Nomor Rekam Medis (`RM-YYYY-XXXX`) berurutan secara otomatis dengan row locking MySQL.
- **Autentikasi Aman & Proteksi Bot**:
  - Proteksi formulir login & lupa sandi dengan **Google reCAPTCHA v2** ("Saya bukan robot").
  - Otentikasi dua langkah & reset kata sandi menggunakan **Email OTP 6-Digit via SMTP** (`smtp.gmail.com:587 TLS`).
  - Pengelolaan sesi otentikasi berbasis **JSON Web Token (JWT Bearer HS256)** dan enkripsi rekam medis **AES-256-CBC**.
- **Arsitektur Database**:
  - MySQL 8.4 dengan integritas referensial, foreign key cascading, dan 13 migrasi skema.
  - Model data terstandarisasi untuk peran Pasien, Dokter, Staf, Poliklinik, Jadwal, Antrean, dan Rekam Medis.

## Dokumentasi Lengkap

Seluruh dokumentasi teknis dan panduan integrasi API tersimpan di direktori [docs/](file:///root/Melissa/kliniku/backend/docs/):

- 📘 [Dokumentasi Lengkap API KLINIKU](file:///root/Melissa/kliniku/backend/docs/API_DOCUMENTATION.md) — Spesifikasi seluruh endpoint API, parameter request, contoh response, dan alur integrasi.
- 🔐 [Dokumentasi Keamanan](file:///root/Melissa/kliniku/backend/docs/security/README.md) — Password hashing, Google reCAPTCHA v2, Email OTP, SQL Injection prevention, dan Rate Limiting.

## Menjalankan Lingkungan Pengembangan

1. Pastikan Docker dan Docker Compose telah terpasang.
2. Jalankan container:
   ```bash
   docker compose up -d
   ```
3. Menjalankan pengujian otomatis (PHPUnit / Pest):
   ```bash
   docker compose exec app php artisan test
   ```
