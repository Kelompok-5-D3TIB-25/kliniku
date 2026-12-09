# Panduan Teknis One-Time Password (OTP) 2FA — KLINIKU

> **Ringkas**: setelah kata sandi + reCAPTCHA valid, JWT belum diterbitkan. Pengguna harus memasukkan OTP 6 digit yang dikirim ke email. OTP berlaku 5 menit, maksimal 5 percobaan salah, dan dihapus setelah dipakai. Nomor baris mengacu pada revisi kode saat dokumen ini ditulis.

---

## 1. Ringkasan

| Aspek | Implementasi di KLINIKU |
| :--- | :--- |
| Pembuatan kode | `random_int(100000, 999999)` — CSPRNG, 6 digit |
| Session ID | `otp_` + 32 karakter hex |
| Penyimpanan | Cache (`CACHE_STORE`), key `email_otp_session_<id>` |
| Masa berlaku | 300 detik + 30 detik grace (TTL cache) |
| Batas percobaan | 5 kali salah → sesi dihapus |
| Pengiriman | `OtpMail` via SMTP (`MAIL_*`) |
| Output akhir | JWT HS256 dari `JwtService::generateToken()` |
| Reset kata sandi | Implementasi terpisah di `PasswordResetController` |

---

## 2. Arsitektur & Siklus Hidup Sesi OTP

1. **Inisiasi** (`login`): kredensial valid → kode OTP dibuat → sesi disimpan di cache → email dikirim → response berisi `otp_session_id`.
2. **Verifikasi** (`verify-otp`): sesi diambil dari cache → kode dibandingkan → sukses: JWT diterbitkan + sesi dihapus; gagal: `failed_attempts` bertambah.
3. **Kirim ulang** (`resend-otp`): sesi lama dihapus → kode + session ID baru → email baru dikirim.
4. **Kedaluwarsa**: TTL cache habis → `verify-otp` mengembalikan `410`.

---

## 3. Alur Kerja Sistem (Sequence Diagram)

```mermaid
sequenceDiagram
    autonumber
    actor User as Pengguna
    participant API as Backend KLINIKU
    participant Cache as Cache Store (database)
    participant SMTP as SMTP Gmail
    participant Mail as Email Pengguna

    Note over User,Mail: TAHAP 1 - LOGIN & KIRIM OTP
    User->>API: POST /api/login (kredensial + reCAPTCHA)
    API->>API: Generate OTP 6 digit + session ID
    API->>Cache: put(email_otp_session_<id>, TTL 330s)
    API->>SMTP: OtpMail
    SMTP-->>Mail: Email OTP
    API-->>User: 200 OK (otp_session_id, masked_email)

    Note over User,Mail: TAHAP 2 - VERIFIKASI
    User->>API: POST /api/verify-otp (otp_session_id, otp_code)
    API->>Cache: get(email_otp_session_<id>)
    alt sesi tidak ada / kedaluwarsa
        API-->>User: 410 expired
    else kode salah
        API->>Cache: simpan failed_attempts (atau hapus jika ke-5)
        API-->>User: 422 invalid_code / locked
    else kode benar
        API->>Cache: forget(sesi)
        API->>API: JwtService::generateToken()
        API-->>User: 200 OK (JWT + profil)
    end
```

---

## 4. Berkas dan Potongan Kode Terkait

### 4.1 Penerbitan OTP saat Login

**File**: `backend/app/Http/Controllers/Api/LoginController.php` — baris 126-143, method `login()`

```php
// 5. Generate 6-Digit OTP Code & Session ID
$otpCode = sprintf('%06d', random_int(100000, 999999));
$sessionId = 'otp_' . bin2hex(random_bytes(16));
$expiresIn = 300; // 5 minutes

// Store session in Cache
Cache::put('email_otp_session_' . $sessionId, [
    'user_id' => $user->user_id,
    'user_nik' => $user->user_nik,
    'email' => $user->user_email,
    'otp_code' => $otpCode,
    'expires_at' => now()->addSeconds($expiresIn)->timestamp,
], now()->addSeconds($expiresIn + 30));

// 6. Send OTP Email via SMTP
$isSimulation = false;
try {
    Mail::to($user->user_email)->send(new OtpMail($user->user_nama, $otpCode, $expiresIn));
```

**Apa yang dilakukan**:

- Baris 127-129: kode dari CSPRNG, session ID acak, masa berlaku 300 detik.
- Baris 132-138: sesi di cache dengan TTL 330 detik. `expires_at` dipakai menghitung sisa waktu saat kode salah.
- Baris 143: email HTML via `OtpMail` (`resources/views/emails/otp.blade.php`). Di `local`/`testing` kegagalan SMTP → `is_simulation: true` + `preview_otp`; di produksi → `500`.

### 4.2 Verifikasi, Lockout, & Pemusnahan Sesi

**File**: `backend/app/Http/Controllers/Api/LoginController.php` — baris 224-257, method `verifyOtp()`

```php
$session = Cache::get('email_otp_session_' . $sessionId);

if (!$session) {
    return response()->json([
        'success' => false,
        'status' => 'expired',
        'message' => 'Sesi verifikasi OTP tidak ditemukan atau telah kedaluwarsa. Silakan lakukan login ulang.',
    ], 410);
}

// Validate OTP code
if ($inputCode !== (string) $session['otp_code']) {
    $failedAttempts = ($session['failed_attempts'] ?? 0) + 1;
    if ($failedAttempts >= 5) {
        Cache::forget('email_otp_session_' . $sessionId);
        return response()->json([
            'success' => false,
            'status' => 'locked',
            'message' => 'Terlalu banyak percobaan kode OTP yang salah. Sesi telah dibatalkan demi keamanan. Silakan login ulang.',
        ], 422);
    }

    $session['failed_attempts'] = $failedAttempts;
    $remainingSeconds = max(1, ($session['expires_at'] ?? now()->timestamp) - now()->timestamp);
    Cache::put('email_otp_session_' . $sessionId, $session, $remainingSeconds);

    $attemptsLeft = 5 - $failedAttempts;
    return response()->json([
        'success' => false,
        'status' => 'invalid_code',
        'message' => "Kode OTP yang Anda masukkan salah. Sisa kesempatan: {$attemptsLeft} kali.",
        'attempts_left' => $attemptsLeft,
    ], 422);
}
```

Sukses, baris 269-271:

```php
// Issue JWT token
$token = $this->jwtService->generateToken($user);
Cache::forget('email_otp_session_' . $sessionId);
```

**Apa yang dilakukan**: sesi hilang/kedaluwarsa → `410`; kode salah 1-4 kali → sesi disimpan ulang dengan counter → `422`; salah ke-5 → sesi dihapus → `422 locked`; kode benar → JWT diterbitkan lalu sesi dihapus (sekali pakai).

### 4.3 Kirim Ulang OTP

**File**: `backend/app/Http/Controllers/Api/LoginController.php` — baris 302-332, method `resendOtp()`

```php
$sessionId = $request->input('otp_session_id') ?: $request->input('request_id');
$session = $sessionId ? Cache::get('email_otp_session_' . $sessionId) : null;

if (!$session) {
    return response()->json([
        'success' => false,
        'message' => 'Sesi verifikasi sebelumnya tidak ditemukan atau telah kedaluwarsa. Silakan login kembali.',
    ], 404);
}

$user = User::find($session['user_id']);
if (!$user) {
    return response()->json([
        'success' => false,
        'message' => 'Pengguna tidak ditemukan.',
    ], 404);
}

Cache::forget('email_otp_session_' . $sessionId);

$newOtpCode = sprintf('%06d', random_int(100000, 999999));
$newSessionId = 'otp_' . bin2hex(random_bytes(16));
$expiresIn = 300;

Cache::put('email_otp_session_' . $newSessionId, [
    'user_id' => $user->user_id,
    'user_nik' => $user->user_nik,
    'email' => $user->user_email,
    'otp_code' => $newOtpCode,
    'expires_at' => now()->addSeconds($expiresIn)->timestamp,
], now()->addSeconds($expiresIn + 30));
```

**Apa yang dilakukan**: sesi lama dihapus, kode + session ID baru dibuat, email baru dikirim. Rute dibatasi `throttle:otp_resend` (3/menit).

### 4.4 OTP Reset Kata Sandi

**File**: `backend/app/Http/Controllers/Api/PasswordResetController.php`

Konstanta, baris 21-25:

```php
private const OTP_CACHE_PREFIX = 'password_reset_session_';
private const TOKEN_CACHE_PREFIX = 'password_reset_token_';
private const OTP_TTL_SECONDS = 300;
private const RESET_TOKEN_TTL_SECONDS = 600;
private const MAX_FAILED_ATTEMPTS = 5;
```

Penyimpanan OTP, method `dispatchResetOtp()`, baris 329-342:

```php
protected function dispatchResetOtp(User $user, string $messageTemplate): JsonResponse
{
    $otpCode = sprintf('%06d', random_int(100000, 999999));
    $sessionId = 'rst_' . bin2hex(random_bytes(16));
    $expiresIn = self::OTP_TTL_SECONDS;
    $cacheKey = self::OTP_CACHE_PREFIX . $sessionId;

    Cache::put($cacheKey, [
        'user_id' => $user->user_id,
        'email' => $user->user_email,
        'otp_code' => $otpCode,
        'expires_at' => now()->addSeconds($expiresIn)->timestamp,
        'failed_attempts' => 0,
    ], now()->addSeconds($expiresIn + 30));
```

Penerbitan token reset setelah OTP benar, baris 215-228:

```php
// Consume OTP session immediately so OTP cannot be reused
Cache::forget($cacheKey);

$resetToken = bin2hex(random_bytes(32));
Cache::put(
    self::TOKEN_CACHE_PREFIX . $sessionId,
    [
        'user_id' => $user->user_id,
        'token_hash' => hash('sha256', $resetToken),
        'expires_at' => now()->addSeconds(self::RESET_TOKEN_TTL_SECONDS)->timestamp,
        'failed_attempts' => 0,
    ],
    now()->addSeconds(self::RESET_TOKEN_TTL_SECONDS)
);
```

**Apa yang dilakukan**: OTP reset berlaku 300 detik, maksimal 5 percobaan. Setelah OTP benar, sesi OTP dihapus dan token reset (600 detik) diterbitkan; yang disimpan adalah hash SHA-256 token, bukan token aslinya.

---

## 5. Katalog Rute API Terkait

| Endpoint | Throttle | Fungsi |
| :--- | :--- | :--- |
| `POST /api/login` | `login` (5/menit) | Terbitkan sesi OTP + kirim email. |
| `POST /api/verify-otp` | `otp` (5/menit) | Verifikasi kode → JWT. |
| `POST /api/resend-otp` | `otp_resend` (3/menit) | Kirim ulang kode baru. |
| `POST /api/forgot-password` | `forgot_password` (5/menit) | Kirim OTP reset. |
| `POST /api/forgot-password/verify-otp` | `otp` (5/menit) | Verifikasi OTP reset. |
| `POST /api/reset-password` | `forgot_password` (5/menit) | Ganti kata sandi dengan token reset. |

Payload kirim ulang:

```json
{
  "otp_session_id": "otp_9c118683..."
}
```

---

## 6. Pengujian Otomatis

```bash
docker compose exec app php artisan test --filter=SecurityFeaturesTest
```

| Test | Yang diverifikasi |
| :--- | :--- |
| `test_otp_is_single_use_and_cannot_be_reused_after_successful_verification` | Verifikasi pertama `200`; percobaan kedua dengan sesi yang sama `410`. |
| `test_otp_cannot_be_verified_after_expiration` | Sesi tidak ada/kedaluwarsa → `410`, `status: expired`. |
| `test_otp_session_is_locked_and_cleared_after_5_failed_attempts` | Salah 1-4 → `422 invalid_code` dengan `attempts_left`; ke-5 → `422 locked`; kode benar setelahnya → `410`. |

Potongan test single-use (`backend/tests/Feature/SecurityFeaturesTest.php` baris 146-182):

```php
public function test_otp_is_single_use_and_cannot_be_reused_after_successful_verification(): void
{
    $sessionId = 'test_single_use_session_' . uniqid();
    $otpCode = '654321';
    $user = User::where('user_role', 'pasien')->first();

    // Put active OTP session into cache with 300s TTL
    Cache::put('email_otp_session_' . $sessionId, [
        'user_id' => $user->user_id,
        'user_nik' => $user->user_nik,
        'email' => $user->user_email,
        'otp_code' => $otpCode,
        'expires_at' => now()->addSeconds(300)->timestamp,
    ], 300);

    // First verification attempt: MUST SUCCEED (200 OK)
    $firstAttempt = $this->postJson('/api/v1/verify-otp', [
        'otp_session_id' => $sessionId,
        'otp_code' => $otpCode,
    ]);
    $firstAttempt->assertStatus(200);
    $firstAttempt->assertJson([
        'success' => true,
        'data' => ['status' => 'verified'],
    ]);

    // Second verification attempt with same OTP & session: MUST FAIL (410 Gone / Expired)
    $secondAttempt = $this->postJson('/api/v1/verify-otp', [
        'otp_session_id' => $sessionId,
        'otp_code' => $otpCode,
    ]);
    $secondAttempt->assertStatus(410);
    $secondAttempt->assertJson([
        'success' => false,
        'status' => 'expired',
    ]);
}
```

---

## 7. Panduan Implementasi Frontend (UI/UX)

1. **Input 6 digit**: `<input type="text" maxlength="6" inputmode="numeric" pattern="[0-9]*">`.
2. **Countdown**: tampilkan hitung mundur 5:00; saat habis, nonaktifkan submit dan tampilkan tombol kirim ulang.
3. **Masking email**: tampilkan `masked_email` dari response (mis. `l***i@student.uns.ac.id`), bukan email penuh.
4. **Simpan session**: `otp_session_id` dari response login harus dikirim ke `verify-otp` dan `resend-otp`.
