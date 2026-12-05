<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Mail\ResetPasswordOtpMail;
use App\Models\User;
use App\Services\RecaptchaService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\Validator;

class PasswordResetController extends Controller
{
    private const OTP_CACHE_PREFIX = 'password_reset_session_';
    private const TOKEN_CACHE_PREFIX = 'password_reset_token_';
    private const OTP_TTL_SECONDS = 300;
    private const RESET_TOKEN_TTL_SECONDS = 600;
    private const MAX_FAILED_ATTEMPTS = 5;

    public function __construct(protected RecaptchaService $recaptchaService)
    {
    }

    /**
     * Step 1: Validate NIK, Email & reCAPTCHA, then send 6-digit Password Reset OTP via SMTP.
     */
    public function forgotPassword(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'nik' => ['required', 'string', 'regex:/^\d{16}$/'],
            'email' => ['required', 'string', 'email'],
            'recaptcha_token' => ['required', 'string'],
        ], [
            'nik.required' => 'NIK wajib diisi.',
            'nik.regex' => 'NIK harus terdiri dari 16 digit angka.',
            'email.required' => 'Alamat email terdaftar wajib diisi.',
            'email.email' => 'Format alamat email tidak valid.',
            'recaptcha_token.required' => 'Verifikasi reCAPTCHA wajib diselesaikan.',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Validasi data gagal.',
                'errors' => $validator->errors(),
            ], 422);
        }

        if (!$this->recaptchaService->verify($request->input('recaptcha_token'), $request->ip())) {
            return response()->json([
                'success' => false,
                'message' => 'Verifikasi reCAPTCHA gagal. Pastikan Anda telah mencentang widget "Saya bukan robot" dengan benar.',
                'errors' => [
                    'recaptcha_token' => ['Verifikasi bot reCAPTCHA tidak valid atau telah kedaluwarsa.'],
                ],
            ], 422);
        }

        $nik = trim((string) $request->input('nik'));
        $email = trim(strtolower((string) $request->input('email')));

        $user = User::where('user_nik', $nik)
            ->where('user_email', $email)
            ->first();

        if (!$user) {
            return response()->json([
                'success' => false,
                'message' => 'Data akun dengan kombinasi NIK dan email tersebut tidak ditemukan. Periksa kembali NIK dan email terdaftar Anda.',
            ], 422);
        }

        if ($user->user_status !== 'aktif') {
            return response()->json([
                'success' => false,
                'message' => 'Akun Anda berstatus non-aktif. Silakan hubungi bagian administrasi KLINIKU.',
            ], 403);
        }

        return $this->dispatchResetOtp(
            $user,
            'Kode OTP reset kata sandi telah dikirimkan ke email %s.'
        );
    }

    /**
     * Step 1b: Invalidate previous session and resend a fresh 6-digit Password Reset OTP via SMTP.
     */
    public function resendOtp(Request $request): JsonResponse
    {
        $sessionId = trim((string) ($request->input('reset_session_id') ?? ''));
        if ($sessionId === '') {
            return response()->json([
                'success' => false,
                'message' => 'Parameter reset_session_id wajib disertakan.',
            ], 422);
        }

        $session = Cache::get(self::OTP_CACHE_PREFIX . $sessionId);
        if (!$session || now()->timestamp > ($session['expires_at'] ?? 0)) {
            Cache::forget(self::OTP_CACHE_PREFIX . $sessionId);

            return response()->json([
                'success' => false,
                'status' => 'expired',
                'message' => 'Sesi lupa kata sandi tidak ditemukan atau telah kedaluwarsa. Silakan ulangi pengisian NIK dan email.',
            ], 410);
        }

        $user = User::find($session['user_id'] ?? '');
        if (!$user || empty($user->user_email)) {
            Cache::forget(self::OTP_CACHE_PREFIX . $sessionId);

            return response()->json([
                'success' => false,
                'message' => 'Pengguna tidak ditemukan atau tidak memiliki email terdaftar.',
            ], 410);
        }

        if ($user->user_status !== 'aktif') {
            Cache::forget(self::OTP_CACHE_PREFIX . $sessionId);

            return response()->json([
                'success' => false,
                'message' => 'Akun Anda berstatus non-aktif. Silakan hubungi bagian administrasi KLINIKU.',
            ], 403);
        }

        Cache::forget(self::OTP_CACHE_PREFIX . $sessionId);

        return $this->dispatchResetOtp(
            $user,
            'Kode OTP reset kata sandi baru telah berhasil dikirimkan ke email %s.'
        );
    }

    /**
     * Step 2: Verify 6-digit Password Reset OTP and issue a short-lived one-time reset_token.
     */
    public function verifyOtp(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'reset_session_id' => ['required', 'string'],
            'otp_code' => ['required', 'string', 'regex:/^\d{6}$/'],
        ], [
            'reset_session_id.required' => 'Parameter reset_session_id wajib disertakan.',
            'otp_code.required' => 'Kode OTP 6 digit wajib dimasukkan.',
            'otp_code.regex' => 'Kode OTP harus terdiri dari 6 digit angka.',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Parameter tidak valid.',
                'errors' => $validator->errors(),
            ], 422);
        }

        $sessionId = trim((string) $request->input('reset_session_id'));
        $inputCode = trim((string) $request->input('otp_code'));
        $cacheKey = self::OTP_CACHE_PREFIX . $sessionId;
        $session = Cache::get($cacheKey);

        if (!$session || now()->timestamp > ($session['expires_at'] ?? 0)) {
            Cache::forget($cacheKey);

            return response()->json([
                'success' => false,
                'status' => 'expired',
                'message' => 'Sesi verifikasi OTP reset kata sandi tidak ditemukan atau telah kedaluwarsa. Silakan ulangi permintaan.',
            ], 410);
        }

        if (!hash_equals((string) ($session['otp_code'] ?? ''), $inputCode)) {
            $failedAttempts = ($session['failed_attempts'] ?? 0) + 1;
            if ($failedAttempts >= self::MAX_FAILED_ATTEMPTS) {
                Cache::forget($cacheKey);

                return response()->json([
                    'success' => false,
                    'status' => 'locked',
                    'message' => 'Terlalu banyak percobaan kode OTP yang salah. Sesi reset sandi telah dibatalkan demi keamanan.',
                ], 422);
            }

            $session['failed_attempts'] = $failedAttempts;
            $remainingSeconds = max(1, ($session['expires_at'] ?? now()->timestamp) - now()->timestamp);
            Cache::put($cacheKey, $session, $remainingSeconds);

            $attemptsLeft = self::MAX_FAILED_ATTEMPTS - $failedAttempts;

            return response()->json([
                'success' => false,
                'status' => 'invalid_code',
                'message' => "Kode OTP yang Anda masukkan salah. Sisa kesempatan: {$attemptsLeft} kali.",
                'attempts_left' => $attemptsLeft,
            ], 422);
        }

        $user = User::find($session['user_id'] ?? '');
        if (!$user || $user->user_status !== 'aktif') {
            Cache::forget($cacheKey);

            return response()->json([
                'success' => false,
                'message' => 'Pengguna tidak valid atau akun sedang non-aktif.',
            ], 422);
        }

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

        return response()->json([
            'success' => true,
            'message' => 'Verifikasi OTP berhasil. Silakan buat kata sandi baru Anda.',
            'data' => [
                'status' => 'verified',
                'reset_session_id' => $sessionId,
                'reset_token' => $resetToken,
                'expires_in' => self::RESET_TOKEN_TTL_SECONDS,
            ],
        ], 200);
    }

    /**
     * Step 3: Validate one-time reset_token and update user's password.
     */
    public function resetPassword(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'reset_session_id' => ['required', 'string'],
            'reset_token' => ['required', 'string'],
            'password' => ['required', 'string', 'min:8', 'confirmed'],
        ], [
            'reset_session_id.required' => 'Parameter reset_session_id wajib disertakan.',
            'reset_token.required' => 'Token reset kata sandi wajib disertakan.',
            'password.required' => 'Kata sandi baru wajib diisi.',
            'password.min' => 'Kata sandi baru minimal 8 karakter.',
            'password.confirmed' => 'Konfirmasi kata sandi baru tidak cocok.',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Validasi gagal.',
                'errors' => $validator->errors(),
            ], 422);
        }

        $sessionId = trim((string) $request->input('reset_session_id'));
        $resetToken = trim((string) $request->input('reset_token'));
        $tokenCacheKey = self::TOKEN_CACHE_PREFIX . $sessionId;
        $tokenSession = Cache::get($tokenCacheKey);

        if (!$tokenSession || now()->timestamp > ($tokenSession['expires_at'] ?? 0)) {
            Cache::forget($tokenCacheKey);

            return response()->json([
                'success' => false,
                'status' => 'expired',
                'message' => 'Sesi reset kata sandi tidak ditemukan atau telah kedaluwarsa. Silakan ulangi proses lupa kata sandi.',
            ], 410);
        }

        if (!hash_equals((string) ($tokenSession['token_hash'] ?? ''), hash('sha256', $resetToken))) {
            $failedAttempts = ($tokenSession['failed_attempts'] ?? 0) + 1;
            if ($failedAttempts >= self::MAX_FAILED_ATTEMPTS) {
                Cache::forget($tokenCacheKey);

                return response()->json([
                    'success' => false,
                    'status' => 'locked',
                    'message' => 'Token reset kata sandi tidak valid dan sesi telah dibatalkan. Silakan ulangi proses lupa kata sandi.',
                ], 422);
            }

            $tokenSession['failed_attempts'] = $failedAttempts;
            $remainingSeconds = max(1, ($tokenSession['expires_at'] ?? now()->timestamp) - now()->timestamp);
            Cache::put($tokenCacheKey, $tokenSession, $remainingSeconds);

            return response()->json([
                'success' => false,
                'message' => 'Token reset kata sandi tidak valid.',
            ], 422);
        }

        $user = User::find($tokenSession['user_id'] ?? '');
        if (!$user || $user->user_status !== 'aktif') {
            Cache::forget($tokenCacheKey);

            return response()->json([
                'success' => false,
                'message' => 'Pengguna tidak valid atau akun sedang non-aktif.',
            ], 422);
        }

        $user->user_password = Hash::make((string) $request->input('password'));
        $user->save();

        // Single-use reset token cleanup
        Cache::forget($tokenCacheKey);

        return response()->json([
            'success' => true,
            'message' => 'Kata sandi Anda berhasil direset. Silakan masuk dengan kata sandi baru.',
        ], 200);
    }

    /**
     * Generate, cache, and email a 6-digit password reset OTP for the verified user.
     */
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

        $isSimulation = false;
        try {
            Mail::to($user->user_email)->send(new ResetPasswordOtpMail($user->user_nama, $otpCode, $expiresIn));
        } catch (\Throwable $e) {
            Log::warning('Password reset SMTP Mail sending failed: ' . $e->getMessage(), [
                'user_id' => $user->user_id,
                'email' => $user->user_email,
            ]);

            if (app()->environment('local', 'testing')) {
                $isSimulation = true;
            } else {
                Cache::forget($cacheKey);

                return response()->json([
                    'success' => false,
                    'message' => 'Gagal mengirimkan kode OTP reset kata sandi ke email Anda. Silakan coba kembali sesaat lagi.',
                    'error' => config('app.debug') ? $e->getMessage() : null,
                ], 500);
            }
        }

        $maskedEmail = $this->maskEmail((string) $user->user_email);

        $responsePayload = [
            'success' => true,
            'message' => sprintf($messageTemplate, $maskedEmail),
            'data' => [
                'reset_session_id' => $sessionId,
                'channel' => 'email',
                'masked_email' => $maskedEmail,
                'expires_in' => $expiresIn,
            ],
        ];

        if ($isSimulation) {
            $responsePayload['is_simulation'] = true;
            $responsePayload['data']['is_simulation'] = true;
            $responsePayload['data']['preview_otp'] = $otpCode;
        }

        return response()->json($responsePayload, 200);
    }
}
