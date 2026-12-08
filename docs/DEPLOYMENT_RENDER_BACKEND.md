# Panduan Deployment Backend API KLINIKU ke Render (Standalone REST API)

Panduan ini menjelaskan cara men-deploy **hanya folder `backend/`** (Laravel 13 REST API) ke **Render** sebagai layanan API publik yang berdiri sendiri (*standalone*), sehingga dapat diakses dan dikonsumsi oleh proyek frontend, aplikasi mobile, atau layanan eksternal lainnya.

---

## 1. Arsitektur Layanan

```text
[Proyek Eksternal / Frontend / Mobile App]
                  │
                  ▼  HTTPS (REST JSON + Bearer JWT)
   https://kliniku-api.onrender.com/api/...
                  │
                  ▼
     Render Web Service (Docker PHP 8.4 + Nginx)
                  │
                  ▼  MySQL TCP/SSL (Port 3306 / Custom)
   Managed MySQL Eksternal (Aiven / TiDB Cloud / Filess.io)
```

> [!IMPORTANT]
> **Mengapa menggunakan MySQL Eksternal?**
> Render hanya menyediakan **PostgreSQL** secara *native* dan tidak menyediakan Managed MySQL. Karena skema migrasi KLINIKU menggunakan fitur spesifik MySQL (`enum`, `CHECK` constraint), gunakan layanan MySQL eksternal gratis seperti **Aiven for MySQL**, **TiDB Cloud**, atau **Filess.io**.

---

## 2. Persiapan Database MySQL Eksternal

1. Buat instance **MySQL 8.x** di penyedia pilihan Anda (misalnya Aiven / TiDB Cloud / Filess.io).
2. Buat database bernama `kliniku` (atau gunakan nama database default yang diberikan penyedia).
3. Catat kredensial koneksi berikut:
   - `DB_HOST`
   - `DB_PORT` (umumnya `3306`, atau port khusus seperti `20xxx` di Aiven)
   - `DB_DATABASE`
   - `DB_USERNAME`
   - `DB_PASSWORD`

---

## 3. Membuat `backend/Dockerfile` untuk Render

Karena kode aplikasi berada di subdirektori `backend/`, buat file `backend/Dockerfile` agar Render dapat mem-build image produksi yang ringkas tanpa `devDependencies`:

```dockerfile
FROM shinsenter/laravel:php8.4-nginx

WORKDIR /var/www/html

# Salin seluruh kode backend ke dalam image
COPY . /var/www/html

# Install dependensi Composer khusus produksi
RUN composer install --no-dev --optimize-autoloader --no-interaction \
    && rm -rf tests .phpunit.result.cache \
    && chown -R www-data:www-data /var/www/html/storage /var/www/html/bootstrap/cache \
    && chmod -R 775 /var/www/html/storage /var/www/html/bootstrap/cache

# Pastikan Nginx listen di port 80 (cocok dengan env PORT=80 di Render)
EXPOSE 80
```

Commit dan push `backend/Dockerfile` ke branch `main` di GitHub sebelum membuat service di Render.

---

## 4. Konfigurasi Web Service di Render

1. Masuk ke **Render Dashboard** $\rightarrow$ **New +** $\rightarrow$ **Web Service**.
2. Hubungkan repositori GitHub proyek KLINIKU.
3. Isi pengaturan utama berikut:
   - **Name**: `kliniku-api` (atau sesuai keinginan)
   - **Region**: `Singapore` (terdekat dengan Indonesia)
   - **Branch**: `main`
   - **Root Directory**: `backend`
   - **Runtime**: `Docker`
   - **Instance Type**: `Free` (atau `Starter` jika ingin tanpa *cold start*)
   - **Health Check Path**: `/up`
4. Di bagian **Environment Variables**, tambahkan variabel berikut:

```dotenv
APP_NAME=KLINIKU
APP_ENV=production
APP_KEY=ISI_DENGAN_APP_KEY_ANDA
APP_DEBUG=false
APP_URL=https://kliniku-api.onrender.com
APP_LOCALE=id
APP_FALLBACK_LOCALE=en

PORT=80
BCRYPT_ROUNDS=12

LOG_CHANNEL=stderr
LOG_LEVEL=error

DB_CONNECTION=mysql
DB_HOST=HOST_MYSQL_EKSTERNAL_ANDA
DB_PORT=3306
DB_DATABASE=kliniku
DB_USERNAME=USER_MYSQL_ANDA
DB_PASSWORD=PASSWORD_MYSQL_ANDA

SESSION_DRIVER=database
CACHE_STORE=database
QUEUE_CONNECTION=database

MAIL_MAILER=smtp
MAIL_HOST=smtp.gmail.com
MAIL_PORT=587
MAIL_USERNAME=lintarkertapati@student.uns.ac.id
MAIL_PASSWORD=wbsuwpicpuccabsl
MAIL_ENCRYPTION=tls
MAIL_FROM_ADDRESS=lintarkertapati@student.uns.ac.id
MAIL_FROM_NAME=KLINIKU

RECAPTCHA_SITE_KEY=6LfEiisuAAAAAM1dgo05Kv4IqPwYUF5NTWbDUN9V
RECAPTCHA_SECRET_KEY=6LfEiisuAAAAAEPuGqfaxFfGOtUGHNdZq0djWVkd

JWT_SECRET=qOzfscDArQqhNI8PzEzxNC9I1OwRu/T/mnQO+YY3sco=
JWT_TTL=86400
```

> [!TIP]
> - `LOG_CHANNEL=stderr` sangat disarankan di Render agar seluruh log error Laravel langsung tampil di tab **Logs** Render Dashboard.
> - `PORT=80` memberi tahu Render agar meneruskan trafik HTTPS eksternal ke port `80` Nginx di dalam container.

5. Klik **Create Web Service** dan tunggu hingga proses build Docker & deploy berstatus **Live**.

---

## 5. Menjalankan Migrasi & Seeder Database

Setelah service **Live**, buka tab **Shell** di Render Dashboard (atau jalankan sekali dari lokal ke host MySQL eksternal tersebut):

```bash
php artisan migrate --force --seed
```

Perintah ini akan membuat seluruh 13 tabel KLINIKU sekaligus mengisi data awal poliklinik, dokter, admin, jadwal, dan pasien (termasuk akun dokter/admin/pasien untuk pengujian).

---

## 6. Mengakses API dari Proyek Lain (Eksternal)

Setelah deploy berhasil, API dapat langsung dipanggil dari proyek lain menggunakan URL Render Anda:

- **Base URL**: `https://kliniku-api.onrender.com/api` *(atau `https://kliniku-api.onrender.com/api/v1`)*
- **CORS**: Secara default Laravel 13 mengizinkan origin `*` pada rute `/api/*`, sehingga proyek frontend/web eksternal di domain mana pun dapat langsung mengakses endpoint ini.

### Contoh Pengujian Cepat

1. **Cek Health & Endpoint Publik**:
   ```bash
   curl https://kliniku-api.onrender.com/up
   curl https://kliniku-api.onrender.com/api/polis
   ```
2. **Contoh Konsumsi dari Proyek Lain (`fetch` / `axios`)**:
   ```js
   const API_BASE = 'https://kliniku-api.onrender.com/api';

   // 1. Ambil daftar poliklinik (Publik)
   const polis = await fetch(`${API_BASE}/polis`).then((r) => r.json());

   // 2. Akses endpoint terproteksi dengan JWT Bearer Token
   const me = await fetch(`${API_BASE}/me`, {
     headers: {
       Accept: 'application/json',
       Authorization: `Bearer ${token}`,
     },
   }).then((r) => r.json());
   ```

Referensi lengkap seluruh endpoint, payload, dan skema respons tersedia di [API_DOCUMENTATION.md](file:///root/Melissa/kliniku/backend/docs/API_DOCUMENTATION.md).

---

## 7. Troubleshooting Umum di Render

| Masalah | Penyebab | Solusi |
| :--- | :--- | :--- |
| **Request pertama lambat (30–50 detik)** | Tier *Free* Render melakukan *sleep* setelah ~15 menit *idle*. | Perilaku normal tier gratis; gunakan cron ping berkala ke `/up` atau upgrade ke tier *Starter*. |
| **Koneksi MySQL ditolak (`SSL required`)** | Penyedia seperti Aiven/TiDB mewajibkan koneksi SSL. | Tambahkan `MYSQL_ATTR_SSL_CA=/etc/ssl/certs/ca-certificates.crt` pada Environment Variables Render. |
| **502 Bad Gateway saat deploy** | Render tidak mendeteksi port container yang terbuka. | Pastikan `PORT=80` terpasang di Environment Variables Render sesuai `EXPOSE 80` pada `Dockerfile`. |
| **reCAPTCHA gagal saat login dari proyek lain** | Domain proyek pemanggil belum terdaftar di Google reCAPTCHA. | Daftarkan domain proyek pemanggil ke **Google reCAPTCHA Admin Console** untuk `RECAPTCHA_SITE_KEY` yang dipakai. |
