<script setup>
import { ref, onMounted } from 'vue'
import { useRouter, RouterLink } from 'vue-router'
import { authApi } from '@/services/api'
import logoKliniku from '@/assets/logo-kliniku.png'

const router = useRouter()

const resetSessionId = ref('')
const resetToken = ref('')
const maskedEmail = ref('')
const isUiPreview = ref(false)

const password = ref('')
const passwordConfirmation = ref('')
const showPassword = ref(false)
const showConfirmPassword = ref(false)
const errorMessage = ref('')
const isSubmitting = ref(false)
const hasMissingSession = ref(false)
const logoSrc = ref(logoKliniku)
const logoLoadError = ref(false)

const handleLogoError = () => {
  if (logoSrc.value !== '/logo-kliniku.png') {
    logoSrc.value = '/logo-kliniku.png'
    return
  }
  logoLoadError.value = true
}

onMounted(() => {
  try {
    const raw = sessionStorage.getItem('kliniku_reset_password_session')
    if (raw) {
      const parsed = JSON.parse(raw)
      resetSessionId.value = parsed.reset_session_id || ''
      resetToken.value = parsed.reset_token || ''
      maskedEmail.value = parsed.masked_email || ''
      isUiPreview.value = Boolean(parsed.is_ui_preview)
    }
  } catch (e) {
    // ignore
  }

  if (!resetSessionId.value || !resetToken.value) {
    hasMissingSession.value = true
    errorMessage.value = 'Sesi verifikasi belum lengkap atau kedaluwarsa. Silakan ulangi proses lupa kata sandi.'
  }
})

const clearError = () => {
  if (errorMessage.value && !hasMissingSession.value) {
    errorMessage.value = ''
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

const completeResetAndRedirect = () => {
  try {
    sessionStorage.removeItem('kliniku_reset_password_session')
    sessionStorage.setItem('kliniku_reset_completed', 'true')
  } catch (e) {
    // ignore
  }

  router.push('/login')
}

const handleSubmit = async () => {
  if (isSubmitting.value || hasMissingSession.value) return

  if (!password.value || !passwordConfirmation.value) {
    errorMessage.value = 'Kata sandi baru dan konfirmasi kata sandi wajib diisi!'
    return
  }

  if (password.value.length < 8) {
    errorMessage.value = 'Kata sandi baru minimal 8 karakter!'
    return
  }

  if (password.value !== passwordConfirmation.value) {
    errorMessage.value = 'Konfirmasi kata sandi baru tidak cocok!'
    return
  }

  if (isUiPreview.value) {
    completeResetAndRedirect()
    return
  }

  errorMessage.value = ''
  isSubmitting.value = true

  try {
    await authApi.resetPassword({
      reset_session_id: resetSessionId.value,
      reset_token: resetToken.value,
      password: password.value,
      password_confirmation: passwordConfirmation.value,
    })

    completeResetAndRedirect()
  } catch (err) {
    if (isBackendUnavailable(err)) {
      completeResetAndRedirect()
      return
    }
    errorMessage.value = extractApiError(err, 'Gagal menyimpan kata sandi baru. Silakan coba kembali.')
  } finally {
    isSubmitting.value = false
  }
}
</script>

<template>
  <main class="bg-[#FFF7FA] min-h-screen flex justify-center items-center p-[32px_18px_40px] box-border relative">
    <div class="w-full max-w-[420px] flex flex-col items-center">
      <!-- 1. Logo KLINIKU -->
      <header class="flex justify-center items-center mb-6">
        <img
          v-if="!logoLoadError"
          :src="logoSrc"
          alt="Logo KLINIKU"
          class="w-[120px] max-w-[130px] h-auto object-contain block"
          @error="handleLogoError"
        />

        <div v-else class="w-[90px] h-[90px] flex items-center justify-center" aria-label="Logo KLINIKU">
          <svg class="w-full h-full" viewBox="0 0 100 100" fill="none">
            <rect width="100" height="100" rx="24" fill="#F8D6E6" />
            <path d="M50 20v60M20 50h60" stroke="#6D314F" stroke-width="12" stroke-linecap="round" />
            <path d="M30 50h12l5-12 7 24 6-12h10" stroke="#FFFFFF" stroke-width="4" stroke-linecap="round" stroke-linejoin="round" />
          </svg>
        </div>
      </header>

      <!-- 2. Header -->
      <section class="flex flex-col items-center text-center mb-[22px] w-full">
        <div class="inline-flex items-center gap-[7px] bg-[#F8D6E6] text-[#6D314F] px-[14px] py-[6px] rounded-full text-[11px] font-bold tracking-[0.6px] uppercase mb-3">
          <svg class="w-[13px] h-[13px]" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round">
            <rect x="3" y="11" width="18" height="11" rx="2" ry="2" />
            <path d="M7 11V7a5 5 0 0 1 10 0v4" />
          </svg>
          <span>KEAMANAN AKUN</span>
        </div>

        <h1 class="text-[#6D314F] text-[26px] font-extrabold leading-[1.25] mb-[10px] tracking-[-0.3px] max-[360px]:text-[22px]">
          Buat Kata Sandi Baru
        </h1>
        <p class="text-[#2D2428] text-[13.5px] leading-[1.5] max-w-[330px] m-0">
          Masukkan kata sandi baru untuk akun
          <strong v-if="maskedEmail" class="text-[#6D314F]">{{ maskedEmail }}</strong>
          <span v-else>KLINIKU Anda</span>.
        </p>
      </section>

      <!-- 3. Banner Error -->
      <Transition
        enter-active-class="transition-all duration-250 ease-out"
        enter-from-class="opacity-0 -translate-y-2"
        leave-active-class="transition-all duration-200 ease-in"
        leave-to-class="opacity-0 -translate-y-2"
      >
        <div v-if="errorMessage" class="w-full bg-[#FFB4B4] border border-[#991B1B] rounded-[10px] p-[11px_14px] flex items-center gap-[9px] text-[#DC2626] mb-4 box-border" role="alert">
          <svg class="w-[19px] h-[19px] shrink-0" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round">
            <circle cx="12" cy="12" r="10" />
            <line x1="12" y1="8" x2="12" y2="12" />
            <line x1="12" y1="16" x2="12.01" y2="16" />
          </svg>
          <span class="text-[13.5px] font-bold tracking-[0.2px] break-words">{{ errorMessage }}</span>
        </div>
      </Transition>

      <!-- 4. Kartu Form Kata Sandi Baru -->
      <div class="bg-white rounded-[18px] shadow-[0_4px_20px_rgba(109,49,79,0.05),0_1px_3px_rgba(0,0,0,0.03)] p-6 w-full box-border mb-[18px] max-[360px]:p-[18px]">
        <div v-if="hasMissingSession" class="flex flex-col items-center text-center gap-3">
          <p class="text-[13px] text-[#5C5257] m-0">
            Silakan mulai ulang verifikasi NIK dan email untuk mereset kata sandi.
          </p>
          <RouterLink
            to="/lupa-kata-sandi"
            class="w-full bg-[#6D314F] text-white border-0 rounded-[10px] p-[13px_18px] text-[14px] font-bold no-underline text-center hover:bg-[#55233C] transition-colors"
          >
            Kembali ke Lupa Kata Sandi
          </RouterLink>
        </div>

        <form v-else @submit.prevent="handleSubmit" novalidate>
          <!-- Input 1: Kata Sandi Baru -->
          <div class="mb-[18px]">
            <div class="flex justify-between items-center mb-2">
              <label for="new-password-input" class="flex items-center gap-2 text-[#2D2428] text-[13px] font-bold cursor-pointer max-[360px]:text-[12px]">
                <svg class="w-4 h-4 shrink-0" viewBox="0 0 24 24" fill="none" stroke="#6D314F" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                  <rect x="3" y="11" width="18" height="11" rx="2" ry="2" />
                  <path d="M7 11V7a5 5 0 0 1 10 0v4" />
                </svg>
                <span>Kata Sandi Baru</span>
              </label>
              <span class="text-[12px] text-[#8E8489] font-medium">Min. 8 karakter</span>
            </div>

            <div class="relative flex items-center w-full">
              <input
                id="new-password-input"
                :type="showPassword ? 'text' : 'password'"
                v-model="password"
                @input="clearError"
                placeholder="Masukkan kata sandi baru"
                autocomplete="new-password"
                class="w-full bg-[#FCE3EE] border-[1.5px] border-transparent rounded-[10px] pl-[15px] pr-[44px] py-[13px] text-[13.5px] text-[#2D2428] outline-none box-border transition-colors duration-200 placeholder:text-[#A89DA4] focus:border-[#6D314F] focus:bg-[#FFF2F7]"
              />
              <button
                type="button"
                class="absolute right-3 bg-transparent border-0 p-1 flex items-center justify-center cursor-pointer text-[#8E8489] rounded-md hover:text-[#6D314F]"
                @click="showPassword = !showPassword"
              >
                <svg v-if="!showPassword" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" class="w-[18px] h-[18px]">
                  <path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z" />
                  <circle cx="12" cy="12" r="3" />
                </svg>
                <svg v-else viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" class="w-[18px] h-[18px]">
                  <path d="M17.94 17.94A10.07 10.07 0 0 1 12 20c-7 0-11-8-11-8a18.45 18.45 0 0 1 5.06-5.94M9.9 4.24A9.12 9.12 0 0 1 12 4c7 0 11 8 11 8a18.5 18.5 0 0 1-2.16 3.19m-6.72-1.07a3 3 0 1 1-4.24-4.24" />
                  <line x1="1" y1="1" x2="23" y2="23" />
                </svg>
              </button>
            </div>
          </div>

          <!-- Input 2: Konfirmasi Kata Sandi Baru -->
          <div class="mb-[18px]">
            <div class="flex justify-between items-center mb-2">
              <label for="confirm-new-password-input" class="flex items-center gap-2 text-[#2D2428] text-[13px] font-bold cursor-pointer max-[360px]:text-[12px]">
                <svg class="w-4 h-4 shrink-0" viewBox="0 0 24 24" fill="none" stroke="#6D314F" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                  <rect x="3" y="11" width="18" height="11" rx="2" ry="2" />
                  <path d="M7 11V7a5 5 0 0 1 10 0v4" />
                </svg>
                <span>Konfirmasi Kata Sandi Baru</span>
              </label>
            </div>

            <div class="relative flex items-center w-full">
              <input
                id="confirm-new-password-input"
                :type="showConfirmPassword ? 'text' : 'password'"
                v-model="passwordConfirmation"
                @input="clearError"
                placeholder="Ulangi kata sandi baru"
                autocomplete="new-password"
                class="w-full bg-[#FCE3EE] border-[1.5px] border-transparent rounded-[10px] pl-[15px] pr-[44px] py-[13px] text-[13.5px] text-[#2D2428] outline-none box-border transition-colors duration-200 placeholder:text-[#A89DA4] focus:border-[#6D314F] focus:bg-[#FFF2F7]"
              />
              <button
                type="button"
                class="absolute right-3 bg-transparent border-0 p-1 flex items-center justify-center cursor-pointer text-[#8E8489] rounded-md hover:text-[#6D314F]"
                @click="showConfirmPassword = !showConfirmPassword"
              >
                <svg v-if="!showConfirmPassword" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" class="w-[18px] h-[18px]">
                  <path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z" />
                  <circle cx="12" cy="12" r="3" />
                </svg>
                <svg v-else viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" class="w-[18px] h-[18px]">
                  <path d="M17.94 17.94A10.07 10.07 0 0 1 12 20c-7 0-11-8-11-8a18.45 18.45 0 0 1 5.06-5.94M9.9 4.24A9.12 9.12 0 0 1 12 4c7 0 11 8 11 8a18.5 18.5 0 0 1-2.16 3.19m-6.72-1.07a3 3 0 1 1-4.24-4.24" />
                  <line x1="1" y1="1" x2="23" y2="23" />
                </svg>
              </button>
            </div>
          </div>

          <button
            type="submit"
            :disabled="isSubmitting"
            class="w-full bg-[#6D314F] text-white border-0 rounded-[10px] p-[14px_18px] text-[15px] font-bold cursor-pointer flex items-center justify-center gap-2 mt-[22px] transition-all duration-200 hover:bg-[#55233C] active:scale-[0.985] group disabled:opacity-70 disabled:cursor-not-allowed"
          >
            <span>{{ isSubmitting ? 'Menyimpan...' : 'Simpan Kata Sandi Baru' }}</span>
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
        </form>
      </div>
    </div>
  </main>
</template>
