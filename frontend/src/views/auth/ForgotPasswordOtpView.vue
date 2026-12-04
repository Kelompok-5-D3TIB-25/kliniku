<script setup>
import { ref, computed, onMounted, onUnmounted, nextTick } from 'vue'
import { useRouter, useRoute } from 'vue-router'
import { authApi } from '@/services/api'
import logoKliniku from '@/assets/logo-kliniku.png'

const router = useRouter()
const route = useRoute()

const resetSessionId = ref('')
const serverMaskedEmail = ref('')
const previewOtp = ref('')
const isUiPreview = ref(false)

const loadResetSession = () => {
  try {
    const raw = sessionStorage.getItem('kliniku_reset_password_session')
    if (raw) {
      const parsed = JSON.parse(raw)
      resetSessionId.value = parsed.reset_session_id || ''
      serverMaskedEmail.value = parsed.masked_email || ''
      previewOtp.value = parsed.preview_otp || ''
      isUiPreview.value = Boolean(parsed.is_ui_preview)
    }
  } catch (e) {
    // ignore
  }
}

const maskedEmail = computed(() => {
  if (serverMaskedEmail.value) return serverMaskedEmail.value
  if (route.query.email) return String(route.query.email)
  return 'alamat email Anda'
})

const otpDigits = ref(['', '', '', '', '', ''])
const inputRefs = ref([])
const isInvalid = ref(false)
const isSubmitting = ref(false)
const isResending = ref(false)
const errorMessage = ref('')
const logoSrc = ref(logoKliniku)
const logoLoadError = ref(false)

const handleLogoError = () => {
  if (logoSrc.value !== '/logo-kliniku.png') {
    logoSrc.value = '/logo-kliniku.png'
    return
  }
  logoLoadError.value = true
}

const timer = ref(45)
let timerInterval = null

const startCountdown = (seconds = 45) => {
  if (timerInterval) clearInterval(timerInterval)
  timer.value = seconds
  timerInterval = setInterval(() => {
    if (timer.value > 0) {
      timer.value--
    } else {
      clearInterval(timerInterval)
    }
  }, 1000)
}

const formattedTimer = computed(() => {
  const minutes = Math.floor(timer.value / 60)
  const seconds = timer.value % 60
  return `${String(minutes).padStart(2, '0')}:${String(seconds).padStart(2, '0')}`
})

onMounted(() => {
  loadResetSession()
  startCountdown(45)
  nextTick(() => {
    if (inputRefs.value[0]) {
      inputRefs.value[0].focus()
    }
  })
})

onUnmounted(() => {
  if (timerInterval) clearInterval(timerInterval)
})

const handleInput = (index, event) => {
  const value = event.target.value
  if (isInvalid.value) {
    isInvalid.value = false
    errorMessage.value = ''
  }

  const numericVal = value.replace(/\D/g, '')
  if (!numericVal) {
    otpDigits.value[index] = ''
    return
  }

  if (numericVal.length > 1) {
    const chars = numericVal.split('').slice(0, 6)
    chars.forEach((char, i) => {
      if (index + i < 6) {
        otpDigits.value[index + i] = char
      }
    })
    const nextIdx = Math.min(index + chars.length, 5)
    nextTick(() => {
      inputRefs.value[nextIdx]?.focus()
    })
    return
  }

  otpDigits.value[index] = numericVal
  if (index < 5) {
    nextTick(() => {
      inputRefs.value[index + 1]?.focus()
    })
  }
}

const handleKeyDown = (index, event) => {
  if (event.key === 'Backspace') {
    if (isInvalid.value) {
      isInvalid.value = false
      errorMessage.value = ''
    }
    if (!otpDigits.value[index] && index > 0) {
      otpDigits.value[index - 1] = ''
      nextTick(() => {
        inputRefs.value[index - 1]?.focus()
      })
    } else {
      otpDigits.value[index] = ''
    }
  } else if (event.key === 'ArrowLeft' && index > 0) {
    inputRefs.value[index - 1]?.focus()
  } else if (event.key === 'ArrowRight' && index < 5) {
    inputRefs.value[index + 1]?.focus()
  }
}

const handlePaste = (event) => {
  event.preventDefault()
  const pastedData = (event.clipboardData || window.clipboardData).getData('text')
  const numericOnly = pastedData.replace(/\D/g, '').slice(0, 6)
  if (numericOnly) {
    const chars = numericOnly.split('')
    otpDigits.value = ['', '', '', '', '', '']
    chars.forEach((c, idx) => {
      if (idx < 6) otpDigits.value[idx] = c
    })
    isInvalid.value = false
    errorMessage.value = ''
    nextTick(() => {
      const focusIdx = Math.min(chars.length, 5)
      inputRefs.value[focusIdx]?.focus()
    })
  }
}

const extractApiError = (err, fallback) => {
  const data = err?.response?.data
  if (data?.errors && typeof data.errors === 'object') {
    const firstErr = Object.values(data.errors).flat()[0]
    if (firstErr) return String(firstErr)
  }
  return data?.message || fallback
}

const isBackendUnavailable = (err) => {
  if (!err?.response) return true
  return [404, 405, 501].includes(err.response.status)
}

const proceedToResetPassword = (sessionId, token, uiPreviewFlag = false) => {
  try {
    sessionStorage.setItem(
      'kliniku_reset_password_session',
      JSON.stringify({
        reset_session_id: sessionId,
        reset_token: token,
        masked_email: serverMaskedEmail.value,
        preview_otp: '',
        is_ui_preview: uiPreviewFlag,
      })
    )
  } catch (e) {
    // ignore
  }

  router.push('/reset-kata-sandi')
}

const verifyResetOtp = async () => {
  if (isSubmitting.value) return

  const code = otpDigits.value.join('')
  if (code.length < 6) {
    isInvalid.value = true
    errorMessage.value = 'Harap masukkan 6 digit kode OTP dengan lengkap.'
    return
  }

  if (!resetSessionId.value) {
    isInvalid.value = true
    errorMessage.value = 'Sesi lupa kata sandi tidak ditemukan. Silakan ulangi pengisian NIK dan email.'
    return
  }

  if (isUiPreview.value) {
    proceedToResetPassword(resetSessionId.value, `ui-preview-token-${Date.now()}`, true)
    return
  }

  isSubmitting.value = true
  isInvalid.value = false
  errorMessage.value = ''

  try {
    const response = await authApi.verifyForgotPasswordOtp({
      reset_session_id: resetSessionId.value,
      otp_code: code,
    })

    const resData = response.data?.data || {}
    proceedToResetPassword(
      resData.reset_session_id || resetSessionId.value,
      resData.reset_token || '',
      false
    )
  } catch (err) {
    if (isBackendUnavailable(err)) {
      proceedToResetPassword(resetSessionId.value, `ui-preview-token-${Date.now()}`, true)
      return
    }

    isInvalid.value = true
    errorMessage.value = extractApiError(err, 'Kode OTP tidak valid atau telah kedaluwarsa.')
  } finally {
    isSubmitting.value = false
  }
}

const resetOtpPreviewUi = () => {
  otpDigits.value = ['', '', '', '', '', '']
  startCountdown(45)
  nextTick(() => {
    inputRefs.value[0]?.focus()
  })
}

const handleResend = async () => {
  if (timer.value > 0 || isResending.value) return

  if (!resetSessionId.value) {
    isInvalid.value = true
    errorMessage.value = 'Sesi reset kata sandi tidak ditemukan. Silakan ulangi dari halaman Lupa Kata Sandi.'
    return
  }

  if (isUiPreview.value) {
    previewOtp.value = previewOtp.value || '123456'
    isInvalid.value = false
    errorMessage.value = ''
    resetOtpPreviewUi()
    return
  }

  isResending.value = true
  isInvalid.value = false
  errorMessage.value = ''

  try {
    const response = await authApi.resendForgotPasswordOtp({
      reset_session_id: resetSessionId.value,
    })

    const resData = response.data?.data || {}
    resetSessionId.value = resData.reset_session_id || resetSessionId.value
    if (resData.masked_email) {
      serverMaskedEmail.value = resData.masked_email
    }
    previewOtp.value = resData.preview_otp || ''

    try {
      sessionStorage.setItem(
        'kliniku_reset_password_session',
        JSON.stringify({
          reset_session_id: resetSessionId.value,
          masked_email: serverMaskedEmail.value,
          expires_in: resData.expires_in || 300,
          preview_otp: previewOtp.value,
          reset_token: '',
          is_ui_preview: false,
        })
      )
    } catch (e) {
      // ignore
    }

    resetOtpPreviewUi()
  } catch (err) {
    if (isBackendUnavailable(err)) {
      isUiPreview.value = true
      previewOtp.value = previewOtp.value || '123456'
      resetOtpPreviewUi()
      return
    }

    isInvalid.value = true
    errorMessage.value = extractApiError(err, 'Gagal mengirimkan kode OTP baru.')
  } finally {
    isResending.value = false
  }
}
</script>

<template>
  <main class="bg-[#FFF7FA] min-h-screen w-full flex justify-center items-start p-[24px_20px_36px] box-border relative">
    <div class="w-full max-w-[420px] flex flex-col items-center">
      <!-- 1. Logo & Header -->
      <header class="flex flex-col items-center text-center mb-[20px] w-full">
        <div class="flex justify-center items-center mb-3">
          <img
            v-if="!logoLoadError"
            :src="logoSrc"
            alt="Logo KLINIKU"
            class="w-[105px] max-w-[115px] h-auto object-contain block"
            @error="handleLogoError"
          />

          <div v-else class="w-16 h-16 flex items-center justify-center" aria-label="Logo KLINIKU">
            <svg class="w-full h-full" viewBox="0 0 100 100" fill="none">
              <rect width="100" height="100" rx="24" fill="#F8D6E6" />
              <path d="M50 20v60M20 50h60" stroke="#6D314F" stroke-width="12" stroke-linecap="round" />
              <path d="M30 50h12l5-12 7 24 6-12h10" stroke="#FFFFFF" stroke-width="4" stroke-linecap="round" stroke-linejoin="round" />
            </svg>
          </div>
        </div>

        <h1 class="text-[#1F1A1D] text-[22px] font-extrabold leading-[1.25] mb-[8px] tracking-[-0.2px]">
          Verifikasi OTP Reset Sandi
        </h1>
        <p class="text-[#3D3338] text-[13.5px] leading-[1.5] max-w-[340px] m-0">
          Masukkan 6 digit kode OTP reset kata sandi yang telah dikirimkan ke email <strong class="text-[#1F1A1D] font-bold">{{ maskedEmail }}</strong>
        </p>
      </header>

      <!-- 2. Alert Error -->
      <Transition
        enter-active-class="transition-all duration-250 ease-out"
        enter-from-class="opacity-0 -translate-y-2"
        leave-active-class="transition-all duration-200 ease-in"
        leave-to-class="opacity-0 -translate-y-2"
      >
        <div
          v-if="isInvalid"
          class="w-full bg-[#FFD6D6] border border-[#F87171] rounded-[10px] p-[11px_14px] flex items-center gap-[9px] text-[#DC2626] mb-4 box-border shadow-sm"
          role="alert"
        >
          <svg class="w-[19px] h-[19px] shrink-0" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">
            <circle cx="12" cy="12" r="10" />
            <line x1="12" y1="8" x2="12" y2="12" />
            <line x1="12" y1="16" x2="12.01" y2="16" />
          </svg>
          <span class="text-[13.5px] font-bold tracking-[0.2px] break-words">{{ errorMessage || 'Kode OTP Tidak Valid!' }}</span>
        </div>
      </Transition>

      <!-- 3. Kartu Verifikasi OTP -->
      <div class="bg-white rounded-[22px] shadow-[0_4px_24px_rgba(109,49,79,0.06),0_1px_3px_rgba(0,0,0,0.03)] p-[26px_20px] w-full box-border mb-[18px] flex flex-col items-center">
        <div class="w-[58px] h-[58px] rounded-full bg-[#FCE4EC] flex items-center justify-center mb-6">
          <svg class="w-8 h-8 text-[#6D314F]" viewBox="0 0 24 24" fill="currentColor">
            <path d="M12 2L4 5v6.09c0 5.05 3.41 9.76 8 10.91 4.59-1.15 8-5.86 8-10.91V5l-8-3z" />
            <path d="M9.2 12l2 2 3.8-4" fill="none" stroke="#FFFFFF" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" />
          </svg>
        </div>

        <!-- 6 Digit Input OTP -->
        <div class="flex items-center justify-center gap-[8px] w-full max-w-[340px]" @paste="handlePaste">
          <input
            v-for="(digit, idx) in otpDigits"
            :key="idx"
            :ref="el => inputRefs[idx] = el"
            type="text"
            inputmode="numeric"
            pattern="[0-9]*"
            maxlength="1"
            :value="digit"
            @input="handleInput(idx, $event)"
            @keydown="handleKeyDown(idx, $event)"
            :class="[
              'w-[44px] h-[50px] text-center text-[22px] font-extrabold rounded-[10px] transition-all duration-150 outline-none',
              isInvalid
                ? 'bg-[#FFEFEF] border-2 border-[#DC2626] text-[#DC2626] focus:border-[#B91C1C]'
                : 'bg-[#FCEBF3] border-2 border-transparent text-[#1F1A1D] focus:border-[#6D314F] focus:bg-white'
            ]"
          />
        </div>

        <!-- Tombol Verifikasi OTP -->
        <button
          type="button"
          @click="verifyResetOtp"
          :disabled="isSubmitting"
          class="w-full bg-[#6D314F] text-white border-0 rounded-[10px] p-[14px_18px] text-[15px] font-bold cursor-pointer flex items-center justify-center gap-2 mt-[22px] transition-all duration-200 hover:bg-[#55233C] active:scale-[0.985] group disabled:opacity-70 disabled:cursor-not-allowed"
        >
          <span>{{ isSubmitting ? 'Memverifikasi...' : 'Verifikasi Kode OTP' }}</span>
          <svg
            v-if="!isSubmitting"
            class="w-[17px] h-[17px] transition-transform duration-200 group-hover:translate-x-[3px]"
            viewBox="0 0 24 24"
            fill="none"
            stroke="currentColor"
            stroke-width="2.5"
            stroke-linecap="round"
            stroke-linejoin="round"
          >
            <line x1="5" y1="12" x2="19" y2="12" />
            <polyline points="12 5 19 12 12 19" />
          </svg>
        </button>

        <!-- Kirim Ulang OTP & Kembali -->
        <div class="w-full mt-5 pt-4 border-t border-[#F4E2EB] flex flex-col items-center gap-2 text-[12.5px]">
          <div class="flex items-center gap-1.5 text-[#5C5257]">
            <span>Tidak menerima kode?</span>
            <button
              v-if="timer === 0"
              type="button"
              :disabled="isResending"
              @click="handleResend"
              class="text-[#6D314F] font-bold bg-transparent border-0 p-0 cursor-pointer hover:underline disabled:opacity-60"
            >
              {{ isResending ? 'Mengirim...' : 'Kirim Ulang OTP' }}
            </button>
            <span v-else class="font-bold text-[#6D314F]">
              Kirim ulang dalam {{ formattedTimer }}
            </span>
          </div>

          <button
            type="button"
            @click="router.push('/lupa-kata-sandi')"
            class="text-[#7E7379] hover:text-[#6D314F] font-medium bg-transparent border-0 p-0 cursor-pointer hover:underline"
          >
            &larr; Ubah NIK atau Email
          </button>
        </div>
      </div>

      <!-- 4. Kartu Bantuan -->
      <aside class="w-full bg-[#F8D0E3] rounded-[14px] p-[13px_18px] flex items-center gap-[14px] box-border">
        <div class="w-[42px] h-[42px] rounded-full bg-white flex items-center justify-center shrink-0 shadow-[0_2px_6px_rgba(109,49,79,0.08)]">
          <svg class="w-[21px] h-[21px]" viewBox="0 0 24 24" fill="none" stroke="#6D314F" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
            <path d="M3 18v-6a9 9 0 0 1 18 0v6" />
            <path d="M21 19a2 2 0 0 1-2 2h-1a2 2 0 0 1-2-2v-3a2 2 0 0 1 2-2h3zM3 19a2 2 0 0 0 2 2h1a2 2 0 0 0 2-2v-3a2 2 0 0 0-2-2H3z" />
            <path d="M16 19a4 4 0 0 1-4 4h-1" />
          </svg>
        </div>

        <div class="flex flex-col gap-[2px]">
          <span class="text-[12px] font-bold text-[#2D2428] leading-[1.2]">Kendala Kode OTP Email?</span>
          <a href="tel:085951564958" class="text-[16.5px] font-extrabold text-[#6D314F] tracking-[0.5px] no-underline leading-[1.2] transition-opacity duration-150 hover:opacity-85">0800-1-KLINIK</a>
        </div>
      </aside>
    </div>
  </main>
</template>
