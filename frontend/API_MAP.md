# Pemetaan Endpoint API KLINIKU ke Halaman Vue

Dokumen ini memetakan seluruh endpoint dari `backend/routes/api.php` ke halaman-halaman Vue di `frontend/src/views/`.

- **Base URL (`frontend/.env`)**: `VITE_API_BASE_URL=http://localhost:8080/api`
- **Service Client**: `frontend/src/services/api.js` (otomatis melampirkan header `Authorization: Bearer <token>` dari `localStorage.getItem('token')`)
- **Catatan Prefix**: Seluruh endpoint di `backend/routes/api.php` tersedia melalui alias root `/api/...` maupun prefix versi `/api/v1/...`. Dengan `baseURL` mengarah ke `/api`, panggilan seperti `api.post('/login')` otomatis mengakses `http://localhost:8080/api/login` (atau gunakan `/v1/login` untuk jalur versi eksplisit).

---

## 1. Pemetaan Endpoint Berdasarkan Modul

### A. Autentikasi & Registrasi (Publik & Sesi JWT)

| Method | Endpoint (`/api/...` & `/api/v1/...`) | Akses / Middleware | Halaman Vue (`frontend/src/views/`) | Keterangan |
| :--- | :--- | :--- | :--- | :--- |
| `POST` | `/register`, `/auth/register` | Publik (`throttle:api`) | `auth/RegisterView.vue` | Registrasi akun pasien baru |
| `GET \| POST` | `/check-nik` | Publik (`throttle:api`) | `auth/RegisterView.vue`, `admin/PendaftaranView.vue` | Cek duplikasi / validasi NIK |
| `GET` | `/polis` | Publik (`throttle:api`) | `auth/RegisterView.vue`, `pasien/BookingView.vue`, `admin/JadwalKuotaView.vue` | Daftar poliklinik tersedia |
| `POST` | `/login`, `/auth/login` | Publik (`throttle:login`) | `auth/LoginView.vue` | Login dengan NIK/kredensial + Google reCAPTCHA v2 & kirim OTP |
| `GET \| POST` | `/verify-otp`, `/auth/verify-otp` | Publik (`throttle:otp`) | `auth/OtpView.vue` | Verifikasi OTP 6-digit & penerbitan token JWT |
| `POST` | `/resend-otp`, `/auth/resend-otp` | Publik (`throttle:otp_resend`) | `auth/OtpView.vue` | Kirim ulang kode OTP |
| `GET` | `/me`, `/auth/me` | `jwt.auth` | `pasien/ProfilView.vue`, `pasien/BerandaView.vue`, `dokter/DokterDashboardView.vue`, `admin/DashboardView.vue` | Ambil profil pengguna yang sedang login |
| `POST` | `/logout`, `/auth/logout` | `jwt.auth` | `pasien/ProfilView.vue` (serta aksi logout di dashboard pasien/dokter/admin) | Logout & invalidasi sesi JWT |

### B. Pemesanan Antrean & Kuota Dokter (US-03)

| Method | Endpoint (`/api/...` & `/api/v1/...`) | Akses / Middleware | Halaman Vue (`frontend/src/views/`) | Keterangan |
| :--- | :--- | :--- | :--- | :--- |
| `GET` | `/booking/dokter` | Publik (`throttle:api`) | `pasien/BookingView.vue`, `admin/PendaftaranView.vue`, `admin/JadwalKuotaView.vue` | Daftar dokter dan jadwal praktik |
| `POST` | `/booking/cek-kuota` | Publik (`throttle:api`) | `pasien/BookingView.vue` | Cek sisa kuota dokter (H-7 s/d Hari H) |
| `POST` | `/booking` | `jwt.auth`, `role:pasien` | `pasien/BookingView.vue` | Buat pemesanan antrean online |
| `GET` | `/booking/{id}/tiket` | `jwt.auth` | `pasien/BookingView.vue`, `pasien/BerandaView.vue`, `pasien/RiwayatView.vue` | Detail e-Tiket & kode QR antrean |
| `POST` | `/booking/{id}/batal` | `jwt.auth`, `role:pasien` | `pasien/BerandaView.vue`, `pasien/RiwayatView.vue` | Batalkan pemesanan antrean (`menunggu_checkin`) |

### C. Antrean Pasien, Live Tracker & TV Display (US-02)

| Method | Endpoint (`/api/...` & `/api/v1/...`) | Akses / Middleware | Halaman Vue (`frontend/src/views/`) | Keterangan |
| :--- | :--- | :--- | :--- | :--- |
| `GET` | `/display/tv` | Publik (`throttle:api`) | `tv/TvDisplayView.vue` | Data monitor TV ruang tunggu & teks TTS |
| `GET` | `/antrean/live/{id}` | Publik (`throttle:api`) | `pasien/BerandaView.vue` | Live tracking posisi antrean & estimasi waktu tunggu |
| `GET` | `/antrean/poli/{poli_id}/hari-ini` | Publik (`throttle:api`) | `tv/TvDisplayView.vue`, `pasien/BerandaView.vue` | Daftar antrean poli pada hari ini |
| `GET` | `/antrean/saya` | `jwt.auth`, `role:pasien` | `pasien/BerandaView.vue`, `pasien/RiwayatView.vue` | Daftar antrean aktif / riwayat milik pasien |

### D. Riwayat Medis Pasien (US-07)

| Method | Endpoint (`/api/...` & `/api/v1/...`) | Akses / Middleware | Halaman Vue (`frontend/src/views/`) | Keterangan |
| :--- | :--- | :--- | :--- | :--- |
| `GET` | `/pasien/riwayat-medis` | `jwt.auth`, `role:pasien` | `pasien/RiwayatView.vue` | Daftar riwayat rekam medis pribadi pasien |
| `GET` | `/pasien/riwayat-medis/{id}` | `jwt.auth`, `role:pasien` | `pasien/RiwayatView.vue` | Detail rekam medis pribadi (terdekripsi) |

### E. Portal Dokter Poli (US-05)

| Method | Endpoint (`/api/...` & `/api/v1/...`) | Akses / Middleware | Halaman Vue (`frontend/src/views/`) | Keterangan |
| :--- | :--- | :--- | :--- | :--- |
| `GET` | `/dokter/antrean-hari-ini` | `jwt.auth`, `role:dokter` | `dokter/DokterDashboardView.vue` | Daftar antrean pasien dokter hari ini |
| `GET` | `/dokter/pasien/{pasien_user_id}/rekam-medis` | `jwt.auth`, `role:dokter` | `dokter/DokterDashboardView.vue` | Riwayat rekam medis pasien yang diperiksa |
| `POST` | `/dokter/rekam-medis` | `jwt.auth`, `role:dokter` | `dokter/DokterDashboardView.vue` | Simpan hasil pemeriksaan & rekam medis (AES-256) |

### F. Admin Loket / Staf: Check-in, Walk-in & Pemanggilan Antrean (US-04, US-08)

| Method | Endpoint (`/api/...` & `/api/v1/...`) | Akses / Middleware | Halaman Vue (`frontend/src/views/`) | Keterangan |
| :--- | :--- | :--- | :--- | :--- |
| `POST` | `/loket/checkin-qr` | `jwt.auth`, `role:staf` | `admin/PendaftaranView.vue`, `admin/DashboardView.vue` | Verifikasi QR Code e-Tiket saat check-in loket |
| `POST` | `/loket/pendaftaran-walkin` | `jwt.auth`, `role:staf` | `admin/PendaftaranView.vue` | Pendaftaran pasien walk-in langsung di loket |
| `GET` | `/loket/antrean-hari-ini` | `jwt.auth`, `role:staf` | `admin/DashboardView.vue`, `admin/PendaftaranView.vue` | Monitoring antrean loket hari ini |
| `POST` | `/loket/antrean/{id}/panggil` | `jwt.auth`, `role:staf` | `admin/DashboardView.vue` | Panggil antrean pasien (TV TTS + notifikasi email) |
| `POST` | `/loket/antrean/{id}/panggil-ulang` | `jwt.auth`, `role:staf` | `admin/DashboardView.vue` | Panggil ulang antrean (recall) |
| `POST` | `/loket/antrean/{id}/lewati` | `jwt.auth`, `role:staf` | `admin/DashboardView.vue` | Lewati antrean (skip) |
| `POST` | `/loket/antrean/{id}/layani` | `jwt.auth`, `role:staf` | `admin/DashboardView.vue` | Ubah status antrean menjadi sedang diperiksa |

### G. Admin: Jadwal Dokter, Kuota & Laporan Kunjungan (US-06, US-09)

| Method | Endpoint (`/api/...` & `/api/v1/...`) | Akses / Middleware | Halaman Vue (`frontend/src/views/`) | Keterangan |
| :--- | :--- | :--- | :--- | :--- |
| `GET` | `/admin/jadwal` | `jwt.auth`, `role:staf` | `admin/JadwalKuotaView.vue` | Lihat daftar jadwal & kuota praktik dokter |
| `POST` | `/admin/jadwal` | `jwt.auth`, `role:staf` | `admin/JadwalKuotaView.vue` | Tambah jadwal praktik dokter |
| `PUT` | `/admin/jadwal/{id}` | `jwt.auth`, `role:staf` | `admin/JadwalKuotaView.vue` | Update jadwal, kuota, atau status cuti dokter |
| `DELETE` | `/admin/jadwal/{id}` | `jwt.auth`, `role:staf` | `admin/JadwalKuotaView.vue` | Hapus jadwal praktik dokter |
| `GET` | `/admin/laporan-kunjungan` | `jwt.auth`, `role:staf` | `admin/LaporanView.vue`, `admin/DashboardView.vue` | Rekapitulasi & statistik laporan kunjungan |
| `GET` | `/admin/laporan-kunjungan/export` | `jwt.auth`, `role:staf` | `admin/LaporanView.vue` | Download export laporan kunjungan format CSV |

---

## 2. Ringkasan per Halaman Vue (`frontend/src/views/`)

| File Halaman Vue | Endpoint yang Digunakan |
| :--- | :--- |
| `auth/LoginView.vue` | `POST /login` (atau `/auth/login`) |
| `auth/OtpView.vue` | `POST /verify-otp` (atau `/auth/verify-otp`), `POST /resend-otp` (atau `/auth/resend-otp`) |
| `auth/RegisterView.vue` | `GET\|POST /check-nik`, `GET /polis`, `POST /register` (atau `/auth/register`) |
| `pasien/BerandaView.vue` | `GET /me`, `GET /antrean/saya`, `GET /antrean/live/{id}`, `GET /antrean/poli/{poli_id}/hari-ini`, `GET /booking/{id}/tiket`, `POST /booking/{id}/batal`, `POST /logout` |
| `pasien/BookingView.vue` | `GET /polis`, `GET /booking/dokter`, `POST /booking/cek-kuota`, `POST /booking`, `GET /booking/{id}/tiket` |
| `pasien/ProfilView.vue` | `GET /me`, `POST /logout` |
| `pasien/RiwayatView.vue` | `GET /antrean/saya`, `GET /booking/{id}/tiket`, `POST /booking/{id}/batal`, `GET /pasien/riwayat-medis`, `GET /pasien/riwayat-medis/{id}` |
| `dokter/DokterDashboardView.vue` | `GET /me`, `GET /dokter/antrean-hari-ini`, `GET /dokter/pasien/{pasien_user_id}/rekam-medis`, `POST /dokter/rekam-medis`, `POST /logout` |
| `admin/DashboardView.vue` | `GET /me`, `GET /loket/antrean-hari-ini`, `POST /loket/checkin-qr`, `POST /loket/antrean/{id}/panggil`, `POST /loket/antrean/{id}/panggil-ulang`, `POST /loket/antrean/{id}/lewati`, `POST /loket/antrean/{id}/layani`, `GET /admin/laporan-kunjungan`, `POST /logout` |
| `admin/PendaftaranView.vue` | `GET\|POST /check-nik`, `GET /booking/dokter`, `GET /loket/antrean-hari-ini`, `POST /loket/checkin-qr`, `POST /loket/pendaftaran-walkin` |
| `admin/JadwalKuotaView.vue` | `GET /polis`, `GET /booking/dokter`, `GET /admin/jadwal`, `POST /admin/jadwal`, `PUT /admin/jadwal/{id}`, `DELETE /admin/jadwal/{id}` |
| `admin/LaporanView.vue` | `GET /admin/laporan-kunjungan`, `GET /admin/laporan-kunjungan/export` |
| `tv/TvDisplayView.vue` | `GET /display/tv`, `GET /antrean/poli/{poli_id}/hari-ini` |
