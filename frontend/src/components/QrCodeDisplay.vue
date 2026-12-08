<script setup>
import { ref, watch } from 'vue'
import QRCode from 'qrcode'

const props = defineProps({
  value: {
    type: String,
    default: '',
  },
  size: {
    type: Number,
    default: 136,
  },
  alt: {
    type: String,
    default: 'QR Code E-Tiket KLINIKU',
  },
})

const qrDataUrl = ref('')
const hasError = ref(false)

watch(
  () => [props.value, props.size],
  async ([rawValue, size]) => {
    const text = String(rawValue || '').trim()
    if (!text || text === '-') {
      qrDataUrl.value = ''
      hasError.value = false
      return
    }

    try {
      hasError.value = false
      qrDataUrl.value = await QRCode.toDataURL(text, {
        width: Math.max(160, Number(size || 136) * 2),
        margin: 2,
        errorCorrectionLevel: 'M',
        color: {
          dark: '#1F1A1D',
          light: '#FFFFFF',
        },
      })
    } catch {
      qrDataUrl.value = ''
      hasError.value = true
    }
  },
  { immediate: true }
)
</script>

<template>
  <div class="inline-flex items-center justify-center">
    <img
      v-if="qrDataUrl"
      :src="qrDataUrl"
      :alt="alt"
      :style="{ width: `${size}px`, height: `${size}px` }"
      class="rounded-xl bg-white p-1.5 border border-[#E8D5DF] shadow-2xs object-contain block"
    />
    <div
      v-else
      :style="{ width: `${size}px`, height: `${size}px` }"
      class="rounded-xl bg-white border border-dashed border-[#E8D5DF] flex items-center justify-center text-[11px] font-semibold text-[#8E8489] text-center px-2"
    >
      {{ hasError ? 'Gagal memuat QR' : 'QR belum tersedia' }}
    </div>
  </div>
</template>
