<?php

namespace Tests\Feature;

use App\Mail\ResetPasswordOtpMail;
use App\Models\User;
use App\Services\RecaptchaService;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\RateLimiter;
use Tests\TestCase;

class PasswordResetTest extends TestCase
{
    protected function setUp(): void
    {
        parent::setUp();
        RateLimiter::clear('forgot_password|3179093398983928|127.0.0.1');
        RateLimiter::clear('forgot_password|3372020912254658|127.0.0.1');
        RateLimiter::clear('forgot_password||127.0.0.1');
        RateLimiter::clear('otp_verify|127.0.0.1');
        RateLimiter::clear('otp_resend|127.0.0.1');
        Cache::flush();
    }

    public function test_forgot_password_requires_nik_email_and_recaptcha(): void
    {
        $response = $this->postJson('/api/v1/forgot-password', []);

        $response->assertStatus(422);
        $response->assertJsonValidationErrors(['nik', 'email', 'recaptcha_token']);
    }

    public function test_forgot_password_fails_when_recaptcha_fails(): void
    {
        $this->mock(RecaptchaService::class, function ($mock) {
            $mock->shouldReceive('verify')->once()->andReturn(false);
        });

        $response = $this->postJson('/api/v1/forgot-password', [
            'nik' => '3179093398983928',
            'email' => 'jakesim0067@gmail.com',
            'recaptcha_token' => 'invalid-bot-token',
        ]);

        $response->assertStatus(422);
        $response->assertJsonValidationErrors(['recaptcha_token']);
    }

    public function test_forgot_password_rejects_mismatched_nik_and_email_without_404(): void
    {
        $response = $this->postJson('/api/v1/forgot-password', [
            'nik' => '3179093398983928',
            'email' => 'salah@gmail.com',
            'recaptcha_token' => 'test-valid-token',
        ]);

        // Must return 422 (not 404) so frontend displays validation error instead of UI preview fallback
        $response->assertStatus(422);
        $response->assertJson(['success' => false]);
    }

    public function test_forgot_password_rejects_inactive_user(): void
    {
        $user = User::findOrFail('USR-PAS-0001');
        $originalStatus = $user->user_status;
        $user->update(['user_status' => 'nonaktif']);

        try {
            $response = $this->postJson('/api/v1/forgot-password', [
                'nik' => '3372020912254658',
                'email' => 'lintarkertapati@student.uns.ac.id',
                'recaptcha_token' => 'test-valid-token',
            ]);

            $response->assertStatus(403);
            $response->assertJson(['success' => false]);
        } finally {
            User::where('user_id', 'USR-PAS-0001')->update(['user_status' => $originalStatus]);
        }
    }

    public function test_forgot_password_sends_otp_email_via_smtp_and_renders_template(): void
    {
        Mail::fake();

        $response = $this->postJson('/api/v1/forgot-password', [
            'nik' => '3179093398983928',
            'email' => 'jakesim0067@gmail.com',
            'recaptcha_token' => 'test-valid-token',
        ]);

        $response->assertStatus(200);
        $response->assertJson([
            'success' => true,
            'data' => [
                'channel' => 'email',
                'expires_in' => 300,
            ],
        ]);

        $sessionId = $response->json('data.reset_session_id');
        $this->assertNotEmpty($sessionId);
        $this->assertStringStartsWith('rst_', $sessionId);

        $session = Cache::get('password_reset_session_' . $sessionId);
        $this->assertNotNull($session);
        $this->assertSame('USR-PAS-0101', $session['user_id']);
        $this->assertMatchesRegularExpression('/^\d{6}$/', (string) $session['otp_code']);

        Mail::assertSent(ResetPasswordOtpMail::class, function (ResetPasswordOtpMail $mail) use ($session) {
            $html = $mail->render();
            return $mail->hasTo('jakesim0067@gmail.com')
                && $mail->otpCode === (string) $session['otp_code']
                && str_contains($html, 'Jake Sim')
                && str_contains($html, (string) $session['otp_code']);
        });
    }

    public function test_resend_forgot_password_otp_invalidates_old_session_and_sends_new_email(): void
    {
        Mail::fake();

        $firstResponse = $this->postJson('/api/v1/forgot-password', [
            'nik' => '3179093398983928',
            'email' => 'jakesim0067@gmail.com',
            'recaptcha_token' => 'test-valid-token',
        ]);
        $oldSessionId = $firstResponse->json('data.reset_session_id');

        $resendResponse = $this->postJson('/api/v1/forgot-password/resend-otp', [
            'reset_session_id' => $oldSessionId,
        ]);

        $resendResponse->assertStatus(200);
        $newSessionId = $resendResponse->json('data.reset_session_id');
        $this->assertNotEmpty($newSessionId);
        $this->assertNotEquals($oldSessionId, $newSessionId);
        $this->assertNull(Cache::get('password_reset_session_' . $oldSessionId));

        Mail::assertSent(ResetPasswordOtpMail::class, 2);

        // Using invalidated old session returns 410 Gone
        $oldVerifyResponse = $this->postJson('/api/v1/forgot-password/verify-otp', [
            'reset_session_id' => $oldSessionId,
            'otp_code' => '123456',
        ]);
        $oldVerifyResponse->assertStatus(410);
    }

    public function test_verify_otp_locks_after_five_wrong_attempts(): void
    {
        Mail::fake();

        $response = $this->postJson('/api/v1/forgot-password', [
            'nik' => '3179093398983928',
            'email' => 'jakesim0067@gmail.com',
            'recaptcha_token' => 'test-valid-token',
        ]);
        $sessionId = $response->json('data.reset_session_id');
        $session = Cache::get('password_reset_session_' . $sessionId);
        $wrongOtp = $session['otp_code'] === '000000' ? '999999' : '000000';

        for ($i = 1; $i <= 4; $i++) {
            $failResponse = $this->postJson('/api/v1/forgot-password/verify-otp', [
                'reset_session_id' => $sessionId,
                'otp_code' => $wrongOtp,
            ]);
            $failResponse->assertStatus(422);
            $failResponse->assertJson([
                'status' => 'invalid_code',
                'attempts_left' => 5 - $i,
            ]);
        }

        $lockResponse = $this->postJson('/api/v1/forgot-password/verify-otp', [
            'reset_session_id' => $sessionId,
            'otp_code' => $wrongOtp,
        ]);
        $lockResponse->assertStatus(422);
        $lockResponse->assertJson(['status' => 'locked']);
        $this->assertNull(Cache::get('password_reset_session_' . $sessionId));
    }

    public function test_full_password_reset_flow_updates_password_and_is_single_use(): void
    {
        Mail::fake();
        $user = User::findOrFail('USR-PAS-0101');
        $originalPasswordHash = $user->user_password;

        try {
            // 1. Request OTP via /api/... alias used by frontend
            $forgotResponse = $this->postJson('/api/forgot-password', [
                'nik' => '3179093398983928',
                'email' => 'jakesim0067@gmail.com',
                'recaptcha_token' => 'test-valid-token',
            ]);
            $forgotResponse->assertStatus(200);
            $sessionId = $forgotResponse->json('data.reset_session_id');
            $otpCode = (string) Cache::get('password_reset_session_' . $sessionId)['otp_code'];

            // 2. Verify OTP via /api/forgot-password/verify-otp
            $verifyResponse = $this->postJson('/api/forgot-password/verify-otp', [
                'reset_session_id' => $sessionId,
                'otp_code' => $otpCode,
            ]);
            $verifyResponse->assertStatus(200);
            $verifyResponse->assertJson([
                'success' => true,
                'data' => [
                    'status' => 'verified',
                    'reset_session_id' => $sessionId,
                ],
            ]);
            $resetToken = $verifyResponse->json('data.reset_token');
            $this->assertNotEmpty($resetToken);

            // OTP session is consumed immediately
            $reuseOtpResponse = $this->postJson('/api/forgot-password/verify-otp', [
                'reset_session_id' => $sessionId,
                'otp_code' => $otpCode,
            ]);
            $reuseOtpResponse->assertStatus(410);

            // 3. Wrong reset_token fails with 422
            $badTokenResponse = $this->postJson('/api/reset-password', [
                'reset_session_id' => $sessionId,
                'reset_token' => 'wrong-token-value',
                'password' => 'NewSecret123!',
                'password_confirmation' => 'NewSecret123!',
            ]);
            $badTokenResponse->assertStatus(422);

            // 4. Valid reset_token updates password
            $resetResponse = $this->postJson('/api/reset-password', [
                'reset_session_id' => $sessionId,
                'reset_token' => $resetToken,
                'password' => 'NewSecret123!',
                'password_confirmation' => 'NewSecret123!',
            ]);
            $resetResponse->assertStatus(200);
            $resetResponse->assertJson(['success' => true]);

            $updatedUser = User::findOrFail('USR-PAS-0101');
            $this->assertTrue(Hash::check('NewSecret123!', $updatedUser->user_password));
            $this->assertFalse(Hash::check('Pasien123!', $updatedUser->user_password));

            // 5. Reusing consumed reset_token returns 410
            $reuseResetResponse = $this->postJson('/api/reset-password', [
                'reset_session_id' => $sessionId,
                'reset_token' => $resetToken,
                'password' => 'AnotherSecret123!',
                'password_confirmation' => 'AnotherSecret123!',
            ]);
            $reuseResetResponse->assertStatus(410);
        } finally {
            User::where('user_id', 'USR-PAS-0101')->update(['user_password' => $originalPasswordHash]);
        }
    }

    public function test_reset_password_validates_password_length_and_confirmation(): void
    {
        $response = $this->postJson('/api/reset-password', [
            'reset_session_id' => 'rst_dummy',
            'reset_token' => 'dummy_token',
            'password' => 'short',
            'password_confirmation' => 'mismatch',
        ]);

        $response->assertStatus(422);
        $response->assertJsonValidationErrors(['password']);
    }
}
