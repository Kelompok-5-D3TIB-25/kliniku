# Dokumentasi 5 Fitur Keamanan Sistem KLINIKU

Dokumentasi teknis untuk 5 pilar keamanan backend KLINIKU. Setiap dokumen mengikuti alur yang sama: ringkasan, cara kerja, alur sistem, berkas & potongan kode, rute API, pengujian otomatis, dan panduan pengembang.

---

## Daftar Dokumen Teknis Fitur Keamanan

| No | Modul Keamanan | Cakupan Singkat | Dokumen Lengkap |
| :---: | :--- | :--- | :--- |
| 1 | **Password Security** | Hash bcrypt, verifikasi login, `$hidden` | [01_PASSWORD_SECURITY.md](./01_PASSWORD_SECURITY.md) |
| 2 | **CAPTCHA Verification** | reCAPTCHA v2 di login & lupa kata sandi | [02_CAPTCHA_VERIFICATION.md](./02_CAPTCHA_VERIFICATION.md) |
| 3 | **One-Time Password (OTP)** | OTP email 6 digit, lockout, JWT | [03_ONE_TIME_PASSWORD_OTP.md](./03_ONE_TIME_PASSWORD_OTP.md) |
| 4 | **SQL Injection Prevention** | Prepared statements Eloquent | [04_SQL_INJECTION_PREVENTION.md](./04_SQL_INJECTION_PREVENTION.md) |
| 5 | **Rate Limiting & Throttling** | 5 limiter pada rute API | [05_RATE_LIMITING.md](./05_RATE_LIMITING.md) |

---

## Verifikasi Pengujian Otomatis Seluruh Fitur Keamanan

Seluruh skenario pengujian 5 pilar keamanan terintegrasi dalam test suite PHPUnit (`backend/tests/Feature/SecurityFeaturesTest.php`):

```bash
# Menjalankan pengujian 5 pilar keamanan
docker compose exec app php artisan test --filter=SecurityFeaturesTest

# Menjalankan seluruh pengujian aplikasi
docker compose exec app php artisan test
```

Hasil verifikasi:

```text
SecurityFeaturesTest : 13 test
Seluruh test suite   : 75 test
Status               : Lulus
```
