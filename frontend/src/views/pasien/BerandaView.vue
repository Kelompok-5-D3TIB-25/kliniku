<script setup>
import { ref, computed, onMounted, onUnmounted } from 'vue'
import { useRouter, RouterLink } from 'vue-router'
import api from '@/services/api'
import { downloadTicketPdf } from '@/utils/ticketPdf'
import PatientHeader from '@/components/PatientHeader.vue'
import PatientBottomNav from '@/components/PatientBottomNav.vue'
import QrCodeDisplay from '@/components/QrCodeDisplay.vue'

const router = useRouter()

const activeUser = ref({
  namaLengkap: 'Pasien',
  email: ''
})

// Data Antrean Hari Ini (Aktif)
const activeQueue = ref({
  antreanId: null,
  nomorAntrean: '-',
  sedangDipanggil: '-',
  sisaAntrean: 0,
  dokter: '-',
  poli: '-',
  jamPraktek: '-',
  lokasiRuang: '-',
  kodeRegistrasi: '-'
})

// Data Jadwal Mendatang
const hasUpcomingSchedule = ref(false)
const upcomingSchedule = ref({
  antreanId: null,
  dokterUserId: null,
  poliId: null,
  rawTanggal: '',
  catatan: '',
  tanggal: '-',
  jam: '-',
  nomorAntrean: '-',
  dokter: '-',
  poli: '-',
  jamPraktek: '-',
  lokasiRuang: '-',
  kodeRegistrasi: '-'
})

// State Status Antrean Hari Ini
const isQueueCompleted = ref(false)
const completedQueueData = ref(null)
const hasActiveTodayQueue = ref(false)

// Helper format tanggal YYYY-MM-DD (waktu lokal)
const formatLocalDate = (d) => {
  const year = d.getFullYear()
  const month = String(d.getMonth() + 1).padStart(2, '0')
  const day = String(d.getDate()).padStart(2, '0')
  return `${year}-${month}-${day}`
}

const getTodayDateStr = () => formatLocalDate(new Date())

// Helper nama hari Indonesia dari string YYYY-MM-DD
const getIndonesianDayName = (dateStr) => {
  if (!dateStr) return ''
  const parts = String(dateStr).split('-')
  if (parts.length !== 3) return ''
  const d = new Date(parseInt(parts[0], 10), parseInt(parts[1], 10) - 1, parseInt(parts[2], 10))
  const days = ['Minggu', 'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu']
  return days[d.getDay()] || ''
}

// Helper format tanggal Indonesia uppercase (contoh: RABU , 04 NOV 2026)
const formatDateUpperIndo = (dateStr) => {
  if (!dateStr) return '-'
  const parts = String(dateStr).split('-')
  if (parts.length !== 3) return dateStr
  const y = parseInt(parts[0], 10)
  const m = parseInt(parts[1], 10) - 1
  const dayNum = parseInt(parts[2], 10)
  const d = new Date(y, m, dayNum)
  const days = ['MINGGU', 'SENIN', 'SELASA', 'RABU', 'KAMIS', 'JUMAT', 'SABTU']
  const months = ['JAN', 'FEB', 'MAR', 'APR', 'MEI', 'JUN', 'JUL', 'AGU', 'SEP', 'OKT', 'NOV', 'DES']
  return `${days[d.getDay()]} , ${String(dayNum).padStart(2, '0')} ${months[m]} ${y}`
}

// Helper format jam praktik dari jadwal backend
const formatJamPraktek = (jadwal) => {
  if (!jadwal?.jam_mulai) return '-'
  const start = String(jadwal.jam_mulai).slice(0, 5)
  const end = jadwal.jam_selesai ? String(jadwal.jam_selesai).slice(0, 5) : ''
  return end ? `${start} - ${end} WIB` : `${start} WIB`
}

// Ekstrak pesan error dari response API
const extractApiError = (err, fallback) => {
  const data = err?.response?.data
  if (data?.errors && typeof data.errors === 'object') {
    const firstErr = Object.values(data.errors).flat()[0]
    if (firstErr) return String(firstErr)
  }
  return data?.message || fallback
}

// State Pop Up Notifikasi Login Berhasil
const showLoginSuccessToast = ref(false)
const toastPatientName = ref('')
const profilePhoto = ref('')

// State Notifikasi & Modal Ubah Jadwal Booking
const showRescheduleToast = ref(false)
const isRescheduleModalOpen = ref(false)
const isRescheduling = ref(false)
const isLoadingRescheduleDoctors = ref(false)
const rescheduleError = ref('')
const rescheduleDoctors = ref([])
const rescheduleForm = ref({
  tanggal: '',
  dokterUserId: '',
  jam: '',
  alasan: '',
  previousKeluhan: ''
})

const rescheduleMinDate = computed(() => {
  const d = new Date()
  d.setDate(d.getDate() + 1)
  return formatLocalDate(d)
})
const rescheduleMaxDate = computed(() => {
  const d = new Date()
  d.setDate(d.getDate() + 7)
  return formatLocalDate(d)
})

// Opsi dokter & jadwal praktik dari API (/booking/dokter) sesuai poli booking
const rescheduleScheduleOptions = computed(() => {
  const targetDay = getIndonesianDayName(rescheduleForm.value.tanggal)
  const options = []

  for (const doc of rescheduleDoctors.value) {
    const jadwals = Array.isArray(doc.jadwal) ? doc.jadwal : []
    const matchedJadwal = targetDay
      ? jadwals.find((j) => String(j.hari_nama || '').toLowerCase() === targetDay.toLowerCase())
      : null
    const chosenJadwal = matchedJadwal || jadwals.find((j) => j.status === 'aktif') || jadwals[0]
    const jamShort = chosenJadwal?.jam_mulai
      ? `${String(chosenJadwal.jam_mulai).slice(0, 5)} WIB`
      : 'Jadwal Poli'

    options.push({
      dokterUserId: doc.dokter_user_id,
      dokterNama: doc.nama || '-',
      jamShort,
      jamFull: formatJamPraktek(chosenJadwal),
      hasScheduleOnDay: !targetDay || Boolean(matchedJadwal),
      label: `${jamShort} (${doc.nama || 'Dokter'})`,
    })
  }

  return options
})

const selectedRescheduleOption = computed(() => {
  return (
    rescheduleScheduleOptions.value.find(
      (o) => String(o.dokterUserId) === String(rescheduleForm.value.dokterUserId)
    ) || null
  )
})

const selectRescheduleOption = (opt) => {
  rescheduleForm.value.dokterUserId = opt.dokterUserId
  rescheduleForm.value.jam = opt.jamShort
  rescheduleError.value = ''
}

let rescheduleFetchSeq = 0
const rescheduleDoctorsCache = new Map()

const prefetchRescheduleDoctors = async (poliId) => {
  const cacheKey = String(poliId || 'all')
  if (rescheduleDoctorsCache.has(cacheKey)) return
  try {
    const dokterRes = await api.get('/booking/dokter', {
      params: poliId ? { poli_id: poliId } : {},
    })
    const rawDokters = Array.isArray(dokterRes?.data?.data) ? dokterRes.data.data : []
    rescheduleDoctorsCache.set(cacheKey, rawDokters)
  } catch (e) {
    // Abaikan prefetch error; akan dicoba ulang saat modal dibuka
  }
}

const closeRescheduleModal = () => {
  rescheduleFetchSeq++
  isRescheduleModalOpen.value = false
  isLoadingRescheduleDoctors.value = false
  rescheduleError.value = ''
}

const openRescheduleModal = async () => {
  const fetchId = ++rescheduleFetchSeq
  const current = upcomingSchedule.value
  const cacheKey = String(current.poliId || 'all')
  const cachedDokters = rescheduleDoctorsCache.get(cacheKey) || null

  const defaultDate =
    current.rawTanggal && current.rawTanggal >= rescheduleMinDate.value
      ? current.rawTanggal
      : rescheduleMinDate.value
  rescheduleError.value = ''
  rescheduleForm.value = {
    tanggal: defaultDate,
    dokterUserId: current.dokterUserId || '',
    jam: current.jam || '',
    alasan: '',
    previousKeluhan: current.catatan || ''
  }

  if (cachedDokters) {
    rescheduleDoctors.value = cachedDokters
    if (!rescheduleForm.value.dokterUserId && cachedDokters.length > 0) {
      rescheduleForm.value.dokterUserId = cachedDokters[0].dokter_user_id
    }
    isLoadingRescheduleDoctors.value = false
  } else {
    isLoadingRescheduleDoctors.value = true
  }

  isRescheduling.value = false
  isRescheduleModalOpen.value = true

  try {
    const requests = [
      api.get('/booking/dokter', {
        params: current.poliId ? { poli_id: current.poliId } : {},
      }),
    ]
    if (current.antreanId && !current.catatan) {
      requests.push(api.get(`/booking/${current.antreanId}/tiket`).catch(() => null))
    }

    const [dokterRes, tiketRes] = await Promise.all(requests)
    if (fetchId !== rescheduleFetchSeq || !isRescheduleModalOpen.value) return

    const rawDokters = Array.isArray(dokterRes?.data?.data) ? dokterRes.data.data : []
    rescheduleDoctorsCache.set(cacheKey, rawDokters)
    rescheduleDoctors.value = rawDokters

    if (!rescheduleForm.value.dokterUserId && rawDokters.length > 0) {
      rescheduleForm.value.dokterUserId = rawDokters[0].dokter_user_id
    }

    const tiketDetail = tiketRes?.data?.data
    if (tiketDetail?.catatan) {
      rescheduleForm.value.previousKeluhan = tiketDetail.catatan
    }
  } catch (err) {
    if (fetchId !== rescheduleFetchSeq || !isRescheduleModalOpen.value) return
    if (!cachedDokters) {
      rescheduleError.value = extractApiError(err, 'Gagal memuat daftar jadwal dokter dari server.')
    }
  } finally {
    if (fetchId === rescheduleFetchSeq) {
      isLoadingRescheduleDoctors.value = false
    }
  }
}

const saveReschedule = async () => {
  if (isRescheduling.value) return

  const oldAntreanId = upcomingSchedule.value.antreanId
  const targetDokterId = rescheduleForm.value.dokterUserId || upcomingSchedule.value.dokterUserId
  const targetTanggal = rescheduleForm.value.tanggal

  if (!oldAntreanId) {
    rescheduleError.value = 'ID antrean tidak ditemukan.'
    return
  }
  if (!targetTanggal) {
    rescheduleError.value = 'Tanggal kunjungan baru wajib dipilih.'
    return
  }
  if (targetTanggal < rescheduleMinDate.value) {
    rescheduleError.value = 'Ubah jadwal kunjungan minimal untuk esok hari.'
    return
  }
  if (!targetDokterId) {
    rescheduleError.value = 'Dokter/jadwal praktik wajib dipilih.'
    return
  }

  rescheduleError.value = ''
  isRescheduling.value = true
  let cancelledOld = false

  try {
    // 1. Cek ketersediaan kuota dokter di tanggal baru sebelum membatalkan booking lama
    const quotaRes = await api.post('/booking/cek-kuota', {
      dokter_user_id: targetDokterId,
      tanggal: targetTanggal,
    })
    const quota = quotaRes.data?.data
    if (!quota?.available || (quota?.remaining ?? 0) <= 0) {
      rescheduleError.value = quota?.message || 'Kuota dokter pada tanggal tersebut tidak tersedia atau penuh.'
      return
    }

    // 2. Batalkan booking lama via POST /booking/{id}/batal
    await api.post(`/booking/${oldAntreanId}/batal`)
    cancelledOld = true

    // 3. Buat booking baru via POST /booking (gunakan keluhan sebelumnya jika tidak diisi baru)
    const prevKeluhan = String(rescheduleForm.value.previousKeluhan || '').trim()
    const alasanBaru = String(rescheduleForm.value.alasan || '').trim()
    const keluhanFinal = prevKeluhan || alasanBaru || 'Perubahan jadwal kunjungan'

    const bookingRes = await api.post('/booking', {
      dokter_user_id: targetDokterId,
      tanggal: targetTanggal,
      keluhan: keluhanFinal,
    })

    const newBooking = bookingRes.data?.data
    if (newBooking) {
      const jamFormatted = formatJamPraktek(newBooking.jadwal)
      const isToday = newBooking.antrean_tanggal === getTodayDateStr()

      if (isToday) {
        activeQueue.value = {
          antreanId: newBooking.antrean_id,
          nomorAntrean: newBooking.antrean_nomor || '-',
          sedangDipanggil: '-',
          sisaAntrean: 0,
          dokter: newBooking.dokter?.nama || '-',
          poli: newBooking.poli?.poli_nama || '-',
          jamPraktek: jamFormatted,
          lokasiRuang: newBooking.poli?.poli_nama || 'Poliklinik KLINIKU',
          kodeRegistrasi: newBooking.antrean_qr_code || '-',
        }
        hasActiveTodayQueue.value = true
        isQueueCompleted.value = false
      } else {
        upcomingSchedule.value = {
          antreanId: newBooking.antrean_id,
          dokterUserId: newBooking.dokter?.dokter_user_id || targetDokterId,
          poliId: newBooking.poli?.poli_id || upcomingSchedule.value.poliId,
          rawTanggal: newBooking.antrean_tanggal || targetTanggal,
          catatan: newBooking.catatan || keluhanFinal,
          tanggal: formatDateUpperIndo(newBooking.antrean_tanggal || targetTanggal),
          jam: newBooking.jadwal?.jam_mulai
            ? `${String(newBooking.jadwal.jam_mulai).slice(0, 5)} WIB`
            : '-',
          nomorAntrean: newBooking.antrean_nomor || '-',
          dokter: newBooking.dokter?.nama || '-',
          poli: newBooking.poli?.poli_nama || '-',
          jamPraktek: jamFormatted,
          lokasiRuang: newBooking.poli?.poli_nama || 'Poliklinik KLINIKU',
          kodeRegistrasi: newBooking.antrean_qr_code || '-',
        }
      }
    }

    // Sinkronkan ulang seluruh status antrean & live tracker dari server
    await fetchQueueStatus()

    isRescheduleModalOpen.value = false
    showRescheduleToast.value = true
    setTimeout(() => {
      showRescheduleToast.value = false
    }, 4500)
  } catch (err) {
    if (cancelledOld) {
      await fetchQueueStatus()
    }
    rescheduleError.value = extractApiError(err, 'Gagal mengubah jadwal booking. Silakan coba kembali.')
  } finally {
    isRescheduling.value = false
  }
}

// State Modal Rincian Tiket
const showTicketModal = ref(false)
const selectedTicket = ref(null)
const showDownloadTicketToast = ref(false)
const isDownloadingTicket = ref(false)

const downloadTicketCard = async () => {
  if (!selectedTicket.value || isDownloadingTicket.value) return
  isDownloadingTicket.value = true

  try {
    const ticket = selectedTicket.value
    await downloadTicketPdf({
      nomorAntrean: ticket.nomorAntrean || '-',
      kodeRegistrasi: ticket.kodeRegistrasi || '-',
      namaPasien: activeUser.value?.namaLengkap || 'Pasien',
      tanggal:
        ticket.tanggal && ticket.tanggal !== '-'
          ? ticket.tanggal
          : formatDateUpperIndo(getTodayDateStr()),
      dokter: ticket.dokter || '-',
      poli: ticket.poli || '-',
      jamPraktek: ticket.jamPraktek || ticket.jam || '-',
      lokasiRuang: ticket.lokasiRuang || ticket.poli || '-',
      keluhan: ticket.catatan || '',
    })

    showDownloadTicketToast.value = true
    setTimeout(() => {
      showDownloadTicketToast.value = false
    }, 4000)
  } finally {
    isDownloadingTicket.value = false
  }
}

const openTicketDetails = async (ticket) => {
  selectedTicket.value = ticket
  showTicketModal.value = true

  if (ticket?.antreanId) {
    try {
      const res = await api.get(`/booking/${ticket.antreanId}/tiket`)
      const detail = res.data?.data
      if (detail) {
        selectedTicket.value = {
          ...ticket,
          tanggal: detail.antrean_tanggal ? formatDateUpperIndo(detail.antrean_tanggal) : ticket.tanggal,
          nomorAntrean: detail.antrean_nomor || ticket.nomorAntrean,
          kodeRegistrasi: detail.antrean_qr_code || ticket.kodeRegistrasi,
          dokter: detail.dokter?.nama || ticket.dokter,
          poli: detail.poli?.poli_nama || ticket.poli,
          jamPraktek: formatJamPraktek(detail.jadwal) !== '-' ? formatJamPraktek(detail.jadwal) : ticket.jamPraktek,
          lokasiRuang: detail.poli?.poli_nama || ticket.lokasiRuang,
        }
      }
    } catch (e) {
      // Tetap tampilkan data ringkas yang sudah ada jika detail tiket gagal dimuat
    }
  }
}

// Ambil profil ringkas pasien dari GET /me
const fetchProfile = async () => {
  try {
    const res = await api.get('/me')
    const me = res.data?.data
    if (me) {
      activeUser.value = {
        ...me,
        namaLengkap: me.user_nama || 'Pasien',
        email: me.user_email || '',
        nik: me.user_nik || '',
        norm: me.profile?.norm || '',
      }
      try {
        localStorage.setItem('kliniku_active_user', JSON.stringify(activeUser.value))
      } catch (e) {
        // ignore
      }
    }
  } catch (err) {
    console.warn('Gagal mengambil profil pasien dari /me:', err)
  }
}

// Ambil antrean pasien & status live tracker dari API
const fetchQueueStatus = async () => {
  try {
    const res = await api.get('/antrean/saya')
    const list = Array.isArray(res.data?.data) ? res.data.data : []
    const todayStr = getTodayDateStr()
    const activeStatuses = ['menunggu_checkin', 'menunggu', 'dipanggil', 'sedang_diperiksa']

    // 1. Cari antrean aktif hari ini
    const todayActive = list.find(
      (item) => item.antrean_tanggal === todayStr && activeStatuses.includes(item.antrean_status)
    )

    if (todayActive) {
      isQueueCompleted.value = false
      hasActiveTodayQueue.value = true

      let sedangDipanggil = '-'
      let sisaAntrean = 0

      try {
        const liveRes = await api.get(`/antrean/live/${todayActive.antrean_id}`)
        const liveStatus = liveRes.data?.data?.live_status
        if (liveStatus) {
          sedangDipanggil = liveStatus.sedang_dilayani?.antrean_nomor || '-'
          sisaAntrean = liveStatus.sisa_antrean_di_depan ?? 0
        }
      } catch (liveErr) {
        console.warn('Gagal memuat live tracker antrean:', liveErr)
      }

      activeQueue.value = {
        antreanId: todayActive.antrean_id,
        nomorAntrean: todayActive.antrean_nomor || '-',
        sedangDipanggil,
        sisaAntrean,
        dokter: todayActive.dokter?.nama || '-',
        poli: todayActive.poli?.poli_nama || '-',
        jamPraktek: formatJamPraktek(todayActive.jadwal),
        lokasiRuang: todayActive.poli?.poli_nama || 'Poliklinik KLINIKU',
        kodeRegistrasi: todayActive.antrean_qr_code || '-',
      }
    } else {
      // 2. Cek apakah ada pemeriksaan hari ini yang sudah berstatus 'selesai'
      const todayCompleted = list.find(
        (item) => item.antrean_tanggal === todayStr && item.antrean_status === 'selesai'
      )

      if (todayCompleted) {
        isQueueCompleted.value = true
        hasActiveTodayQueue.value = false
        completedQueueData.value = {
          nomorAntrean: todayCompleted.antrean_nomor || '-',
          dokter: todayCompleted.dokter?.nama || '-',
          poli: todayCompleted.poli?.poli_nama || '-',
          jamPraktek: formatJamPraktek(todayCompleted.jadwal),
          lokasiRuang: todayCompleted.poli?.poli_nama || 'Poliklinik KLINIKU',
          waktuSelesai: todayCompleted.waktu_selesai
            ? `${String(todayCompleted.waktu_selesai).slice(0, 5)} WIB`
            : 'Hari Ini',
        }
      } else {
        isQueueCompleted.value = false
        hasActiveTodayQueue.value = false
        completedQueueData.value = null
      }
    }

    // 3. Cari jadwal mendatang (tanggal > hari ini & status masih aktif)
    const futureActiveList = list
      .filter((item) => item.antrean_tanggal > todayStr && activeStatuses.includes(item.antrean_status))
      .sort((a, b) => String(a.antrean_tanggal).localeCompare(String(b.antrean_tanggal)))

    if (futureActiveList.length > 0) {
      const nextBooking = futureActiveList[0]
      hasUpcomingSchedule.value = true
      upcomingSchedule.value = {
        antreanId: nextBooking.antrean_id,
        dokterUserId: nextBooking.dokter?.dokter_user_id || null,
        poliId: nextBooking.poli?.poli_id || null,
        rawTanggal: nextBooking.antrean_tanggal || '',
        catatan: nextBooking.catatan || '',
        tanggal: formatDateUpperIndo(nextBooking.antrean_tanggal),
        jam: nextBooking.jadwal?.jam_mulai
          ? `${String(nextBooking.jadwal.jam_mulai).slice(0, 5)} WIB`
          : '-',
        nomorAntrean: nextBooking.antrean_nomor || '-',
        dokter: nextBooking.dokter?.nama || '-',
        poli: nextBooking.poli?.poli_nama || '-',
        jamPraktek: formatJamPraktek(nextBooking.jadwal),
        lokasiRuang: nextBooking.poli?.poli_nama || 'Poliklinik KLINIKU',
        kodeRegistrasi: nextBooking.antrean_qr_code || '-',
      }
      prefetchRescheduleDoctors(upcomingSchedule.value.poliId)
    } else {
      hasUpcomingSchedule.value = false
    }
  } catch (err) {
    console.error('Gagal mengambil data antrean dari backend:', err)
    isQueueCompleted.value = false
    hasActiveTodayQueue.value = false
    hasUpcomingSchedule.value = false
  }
}

let queueCheckInterval = null

onMounted(async () => {
  // Cek apakah ada notifikasi login berhasil dari session
  try {
    const notifyName = sessionStorage.getItem('kliniku_show_login_toast')
    if (notifyName) {
      toastPatientName.value = notifyName
      showLoginSuccessToast.value = true
      sessionStorage.removeItem('kliniku_show_login_toast')
      setTimeout(() => {
        showLoginSuccessToast.value = false
      }, 4500)
    }
  } catch (e) {
    // ignore
  }

  // Fallback sementara dari localStorage sebelum response /me tiba
  try {
    const saved = localStorage.getItem('kliniku_active_user')
    if (saved) {
      const parsed = JSON.parse(saved)
      if (parsed) {
        activeUser.value = {
          ...parsed,
          namaLengkap: parsed.namaLengkap || parsed.user_nama || 'Pasien',
          email: parsed.email || parsed.user_email || '',
        }
      }
    }

    const savedProfile = localStorage.getItem('kliniku_patient_profile')
    if (savedProfile) {
      const parsedProf = JSON.parse(savedProfile)
      if (parsedProf.foto) {
        profilePhoto.value = parsedProf.foto
      }
    }
  } catch (e) {
    // ignore
  }

  // Muat profil pasien & status antrean dari backend
  await Promise.all([fetchProfile(), fetchQueueStatus()])

  // Refresh status antrean secara berkala setiap 15 detik
  queueCheckInterval = setInterval(fetchQueueStatus, 15000)
})

onUnmounted(() => {
  if (queueCheckInterval) clearInterval(queueCheckInterval)
})
</script>

<template>
  <div class="w-full min-h-screen bg-[#FFF7FA] flex flex-col relative">
    <!-- Pop Up Toast Notifikasi Pasien (Teleport to body agar berada di atas semua modal) -->
    <Teleport to="body">
      <!-- 1. Toast Login Berhasil -->
      <Transition
        enter-active-class="transition-all duration-300 ease-out"
        enter-from-class="-translate-y-6 opacity-0 scale-95"
        leave-active-class="transition-all duration-200 ease-in"
        leave-to-class="-translate-y-6 opacity-0 scale-95"
      >
        <div
          v-if="showLoginSuccessToast"
          class="fixed top-5 left-1/2 -translate-x-1/2 z-[9999] w-fit max-w-[calc(100vw-32px)] sm:max-w-md bg-white border border-[#A7F3D0] rounded-[16px] p-[10px_16px] shadow-[0_14px_36px_rgba(0,0,0,0.22),0_4px_12px_rgba(16,185,129,0.18)] flex items-center justify-between gap-3 box-border"
          role="alert"
        >
          <div class="flex items-center gap-2.5 min-w-0">
            <div class="w-8 h-8 rounded-full bg-[#EAFBF3] border border-[#A7F3D0] text-[#10B981] flex items-center justify-center shrink-0 shadow-xs">
              <svg class="w-4.5 h-4.5" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.8" stroke-linecap="round" stroke-linejoin="round">
                <polyline points="20 6 9 17 4 12" />
              </svg>
            </div>
            <div class="flex flex-col min-w-0 text-left">
              <div class="flex items-center gap-1.5 flex-wrap">
                <span class="text-[12.5px] font-extrabold text-[#1F1A1D] whitespace-nowrap">Login Berhasil!</span>
                <span class="px-2 py-0.2 bg-[#EAFBF3] text-[#059669] text-[9.5px] font-bold rounded-full whitespace-nowrap">Aktif</span>
              </div>
              <span class="text-[11.5px] text-[#5C5257] leading-tight mt-0.5 break-words">Selamat datang kembali, <strong>{{ toastPatientName }}</strong></span>
            </div>
          </div>

          <button
            type="button"
            @click="showLoginSuccessToast = false"
            class="text-[#9CA3AF] hover:text-[#4B5563] p-1 rounded-lg hover:bg-[#F3F4F6] transition-colors cursor-pointer bg-transparent border-0 shrink-0 ml-1"
            aria-label="Tutup notifikasi"
          >
            <svg class="w-4 h-4" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <line x1="18" y1="6" x2="6" y2="18" />
              <line x1="6" y1="6" x2="18" y2="18" />
            </svg>
          </button>
        </div>
      </Transition>

      <!-- 2. Toast Perubahan Jadwal Booking Berhasil Disimpan -->
      <Transition
        enter-active-class="transition-all duration-300 ease-out"
        enter-from-class="-translate-y-6 opacity-0 scale-95"
        leave-active-class="transition-all duration-200 ease-in"
        leave-to-class="-translate-y-6 opacity-0 scale-95"
      >
        <div
          v-if="showRescheduleToast"
          class="fixed top-5 left-1/2 -translate-x-1/2 z-[9999] w-fit max-w-[calc(100vw-32px)] sm:max-w-md bg-white border border-[#A7F3D0] rounded-[16px] p-[10px_16px] shadow-[0_14px_36px_rgba(0,0,0,0.22),0_4px_12px_rgba(16,185,129,0.18)] flex items-center justify-between gap-3 box-border"
          role="alert"
        >
          <div class="flex items-center gap-2.5 min-w-0">
            <div class="w-8 h-8 rounded-full bg-[#EAFBF3] border border-[#A7F3D0] text-[#10B981] flex items-center justify-center shrink-0 shadow-xs">
              <svg class="w-4.5 h-4.5" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.8" stroke-linecap="round" stroke-linejoin="round">
                <polyline points="20 6 9 17 4 12" />
              </svg>
            </div>
            <div class="flex flex-col min-w-0 text-left">
              <div class="flex items-center gap-1.5 flex-wrap">
                <span class="text-[12.5px] font-extrabold text-[#1F1A1D] whitespace-nowrap">Perubahan Berhasil Disimpan!</span>
                <span class="px-2 py-0.2 bg-[#EAFBF3] text-[#059669] text-[9.5px] font-bold rounded-full whitespace-nowrap">Jadwal Baru</span>
              </div>
              <span class="text-[11.5px] text-[#5C5257] leading-tight mt-0.5 break-words">Jadwal kunjungan Anda telah diperbarui ke tanggal baru</span>
            </div>
          </div>

          <button
            type="button"
            @click="showRescheduleToast = false"
            class="text-[#9CA3AF] hover:text-[#4B5563] p-1 rounded-lg hover:bg-[#F3F4F6] transition-colors cursor-pointer bg-transparent border-0 shrink-0 ml-1"
            aria-label="Tutup notifikasi"
          >
            <svg class="w-4 h-4" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <line x1="18" y1="6" x2="6" y2="18" />
              <line x1="6" y1="6" x2="18" y2="18" />
            </svg>
          </button>
        </div>
      </Transition>

      <!-- 3. Toast Tiket Antrean Berhasil Diunduh -->
      <Transition
        enter-active-class="transition-all duration-300 ease-out"
        enter-from-class="-translate-y-6 opacity-0 scale-95"
        leave-active-class="transition-all duration-200 ease-in"
        leave-to-class="-translate-y-6 opacity-0 scale-95"
      >
        <div
          v-if="showDownloadTicketToast"
          class="fixed top-5 left-1/2 -translate-x-1/2 z-[9999] w-fit max-w-[calc(100vw-32px)] sm:max-w-md bg-white border border-[#A7F3D0] rounded-[16px] p-[10px_16px] shadow-[0_14px_36px_rgba(0,0,0,0.22),0_4px_12px_rgba(16,185,129,0.18)] flex items-center justify-between gap-3 box-border"
          role="alert"
        >
          <div class="flex items-center gap-2.5 min-w-0">
            <div class="w-8 h-8 rounded-full bg-[#EAFBF3] border border-[#A7F3D0] text-[#10B981] flex items-center justify-center shrink-0 shadow-xs">
              <svg class="w-4.5 h-4.5" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.8" stroke-linecap="round" stroke-linejoin="round">
                <polyline points="20 6 9 17 4 12" />
              </svg>
            </div>
            <div class="flex flex-col min-w-0 text-left">
              <div class="flex items-center gap-1.5 flex-wrap">
                <span class="text-[12.5px] font-extrabold text-[#1F1A1D] whitespace-nowrap">E-Tiket Berhasil Diunduh!</span>
                <span class="px-2 py-0.2 bg-[#EAFBF3] text-[#059669] text-[9.5px] font-bold rounded-full whitespace-nowrap">PDF</span>
              </div>
              <span class="text-[11.5px] text-[#5C5257] leading-tight mt-0.5 break-words">Tiket antrean {{ selectedTicket?.nomorAntrean || '' }} berhasil diunduh sebagai PDF</span>
            </div>
          </div>

          <button
            type="button"
            @click="showDownloadTicketToast = false"
            class="text-[#9CA3AF] hover:text-[#4B5563] p-1 rounded-lg hover:bg-[#F3F4F6] transition-colors cursor-pointer bg-transparent border-0 shrink-0 ml-1"
            aria-label="Tutup notifikasi"
          >
            <svg class="w-4 h-4" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <line x1="18" y1="6" x2="6" y2="18" />
              <line x1="6" y1="6" x2="18" y2="18" />
            </svg>
          </button>
        </div>
      </Transition>
    </Teleport>

    <!-- Top Bar Sticky Header -->
    <PatientHeader />

    <!-- Main Content Container -->
    <main class="p-[20px_18px_84px] flex flex-col gap-[20px] box-border">
      <!-- 1. Bagian Sapaan Pasien Dinamis -->
      <section class="flex flex-col">
        <div class="flex items-center gap-4">
          <div class="w-[68px] h-[68px] rounded-full bg-[#D9D9D9] shrink-0 flex items-center justify-center overflow-hidden border border-[#F2CEDD]" aria-label="Foto Pasien">
            <img v-if="profilePhoto" :src="profilePhoto" alt="Foto Pasien" class="w-full h-full object-cover" />
            <!-- Avatar default placeholder -->
            <svg v-else viewBox="0 0 24 24" fill="#A89DA4" class="w-[44px] h-[44px]">
              <path d="M12 12c2.21 0 4-1.79 4-4s-1.79-4-4-4-4 1.79-4 4 1.79 4 4 4zm0 2c-2.67 0-8 1.34-8 4v2h16v-2c0-2.66-5.33-4-8-4z"/>
            </svg>
          </div>
          <div class="flex flex-col gap-0.5 min-w-0">
            <h1 class="text-[19px] font-extrabold text-[#1F1A1D] m-0 tracking-[-0.2px] break-words">Halo, {{ activeUser.namaLengkap || 'Rahmawati' }}</h1>
            <p class="text-[13px] text-[#2D2428] m-0 leading-[1.4] break-words">Semoga lekas pulih dan sehat selalu!</p>
          </div>
        </div>
      </section>

      <!-- 2. Bagian: Jadwal Hari Ini (Antrean Aktif atau Ditandai Selesai) -->
      <section class="flex flex-col">
        <div class="flex items-center justify-between mb-2.5">
          <h2 class="text-[17px] font-extrabold text-[#1F1A1D] tracking-[-0.2px] m-0">Jadwal Hari Ini</h2>

          <!-- Status Tag jika sudah dinyatakan Selesai oleh Admin HARI INI -->
          <span
            v-if="isQueueCompleted"
            class="inline-flex items-center gap-1.5 px-3 py-1 rounded-full text-[11px] font-extrabold bg-[#EAFBF3] text-[#059669] border border-[#A7F3D0]"
          >
            <span class="w-2 h-2 rounded-full bg-[#10B981]"></span>
            <span>Pemeriksaan Selesai</span>
          </span>
        </div>

        <!-- TAMPILAN 1: JIKA SUDAH DINYATAKAN SELESAI HARI INI -->
        <div
          v-if="isQueueCompleted"
          class="bg-[#EAFBF3] border border-[#A7F3D0] rounded-[20px] p-[16px] flex flex-col gap-3 shadow-[0_2px_14px_rgba(16,185,129,0.08)] animate-in fade-in duration-300"
        >
          <!-- Box Utama Status Selesai -->
          <div class="bg-white rounded-[14px] p-4 text-center flex flex-col items-center justify-center shadow-xs border border-[#D1FAE5]">
            <!-- Icon Check Bulat Hijau -->
            <div class="w-12 h-12 rounded-full bg-[#EAFBF3] border-2 border-[#10B981] flex items-center justify-center text-[#10B981] mb-2.5 shadow-xs">
              <svg class="w-6 h-6" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round">
                <polyline points="20 6 9 17 4 12" />
              </svg>
            </div>
            <h3 class="text-[16px] font-black text-[#1F1A1D] m-0">Pelayanan &amp; Antrean Selesai</h3>
            <p class="text-[12.5px] text-[#55464D] mt-1.5 mb-2.5 leading-relaxed max-w-[280px]">
              Nomor antrean <strong class="text-[#6D314F]">{{ completedQueueData?.nomorAntrean || activeQueue.nomorAntrean }}</strong> telah dinyatakan <strong class="text-[#059669]">Selesai</strong> oleh loket pendaftaran &amp; poliklinik.
            </p>
            <span class="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-[#F0FDF4] text-[#15803D] text-[11px] font-bold border border-[#BBF7D0]">
              <svg class="w-3.5 h-3.5" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5">
                <circle cx="12" cy="12" r="10" />
                <polyline points="12 6 12 12 16 14" />
              </svg>
              <span>Selesai pada {{ completedQueueData?.waktuSelesai || 'Hari Ini' }}</span>
            </span>
          </div>

          <!-- Rincian Dokter & Poli yang Telah Selesai Diperiksa -->
          <div class="bg-white rounded-[14px] p-[12px_14px] shadow-xs border border-[#D1FAE5] flex items-start gap-3">
            <div class="w-[50px] h-[50px] rounded-[10px] bg-[#EAFBF3] shrink-0 flex items-center justify-center overflow-hidden border border-[#A7F3D0]">
              <svg class="w-6 h-6 text-[#10B981]" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                <path d="M22 11.08V12a10 10 0 1 1-5.93-9.14" />
                <polyline points="22 4 12 14.01 9 11.01" />
              </svg>
            </div>
            <div class="flex-1 min-w-0">
              <h4 class="text-[13px] font-extrabold text-[#1F1A1D] leading-snug break-words m-0">{{ completedQueueData?.dokter || activeQueue.dokter }}</h4>
              <p class="text-[11px] font-bold text-[#059669] mt-0.5 mb-1 leading-snug break-words m-0">{{ completedQueueData?.poli || activeQueue.poli }}</p>
              <div class="text-[11px] text-[#55464D] flex flex-wrap items-center gap-2">
                <span class="break-words">{{ completedQueueData?.lokasiRuang || activeQueue.lokasiRuang }}</span>
              </div>
            </div>
          </div>

          <!-- Tombol Aksi: Buka Riwayat Rekam Medis -->
          <RouterLink
            to="/riwayat"
            class="w-full py-2.5 px-4 rounded-[12px] bg-[#6D314F] text-white text-[12.5px] font-bold flex items-center justify-center gap-2 no-underline hover:bg-[#58253E] transition-colors shadow-xs"
          >
            <svg class="w-4 h-4" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
              <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z" />
              <polyline points="14 2 14 8 20 8" />
              <line x1="16" y1="13" x2="8" y2="13" />
              <line x1="16" y1="17" x2="8" y2="17" />
            </svg>
            <span>Lihat Resume Medis di Riwayat &rarr;</span>
          </RouterLink>
        </div>

        <!-- TAMPILAN 2: JIKA ANTREAN MASIH BERJALAN HARI INI (BELUM SELESAI) -->
        <div
          v-else-if="hasActiveTodayQueue"
          class="bg-[#FBCDE4] rounded-[20px] p-[13px] flex flex-col gap-[10px] shadow-[0_2px_12px_rgba(109,49,79,0.04)]"
        >
          <!-- Box 1: Nomor Antrean Anda -->
          <div class="bg-white rounded-[14px] py-[15px] px-4 text-center shadow-[0_1px_4px_rgba(0,0,0,0.02)]">
            <p class="text-[11px] font-extrabold text-[#1F1A1D] tracking-[0.5px] uppercase mb-1 m-0">NOMOR ANTREAN ANDA</p>
            <h3 class="text-[32px] font-extrabold text-[#6D314F] leading-none m-0 tracking-tight">{{ activeQueue.nomorAntrean }}</h3>
          </div>

          <!-- Box 2: Dua Kotak Sejajar (Sedang Dipanggil & Sisa Antrean) -->
          <div class="grid grid-cols-2 gap-[10px]">
            <!-- Sedang Dipanggil -->
            <div class="bg-white rounded-[14px] py-[12px] px-2 text-center shadow-[0_1px_4px_rgba(0,0,0,0.02)] flex flex-col items-center justify-center">
              <p class="text-[11.5px] font-bold text-[#1F1A1D] mb-1 m-0">Sedang Dipanggil</p>
              <p class="text-[22px] font-extrabold text-[#6D314F] leading-none m-0">{{ activeQueue.sedangDipanggil }}</p>
            </div>

            <!-- Sisa Antrean -->
            <div class="bg-white rounded-[14px] py-[12px] px-2 text-center shadow-[0_1px_4px_rgba(0,0,0,0.02)] flex flex-col items-center justify-center">
              <p class="text-[11.5px] font-bold text-[#1F1A1D] mb-1 m-0">Sisa Antrean</p>
              <p class="text-[22px] font-extrabold text-[#1F1A1D] leading-none m-0">{{ activeQueue.sisaAntrean }}</p>
            </div>
          </div>

          <!-- Box 3: Detail Dokter & Lokasi -->
          <div class="bg-white rounded-[14px] p-[12px_14px] shadow-[0_1px_4px_rgba(0,0,0,0.02)] flex items-start gap-3">
            <div class="w-[54px] h-[54px] rounded-[10px] bg-[#D9D9D9] shrink-0 flex items-center justify-center overflow-hidden">
              <svg viewBox="0 0 24 24" fill="#A89DA4" class="w-8 h-8">
                <path d="M12 12c2.21 0 4-1.79 4-4s-1.79-4-4-4-4 1.79-4 4 1.79 4 4 4zm0 2c-2.67 0-8 1.34-8 4v2h16v-2c0-2.66-5.33-4-8-4z"/>
              </svg>
            </div>
            <div class="flex-1 min-w-0">
              <h4 class="text-[13.5px] font-extrabold text-[#1F1A1D] leading-snug break-words m-0">{{ activeQueue.dokter }}</h4>
              <p class="text-[11px] font-semibold text-[#8C4B6A] mt-0.5 mb-2 leading-snug break-words m-0">{{ activeQueue.poli }}</p>
              <div class="flex flex-wrap items-center gap-x-4 gap-y-1.5 text-[11px] font-semibold text-[#1F1A1D]">
                <div class="flex items-center gap-1.5 min-w-0">
                  <svg class="w-3.5 h-3.5 text-[#1F1A1D] shrink-0" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <circle cx="12" cy="12" r="10" />
                    <polyline points="12 6 12 12 16 14" />
                  </svg>
                  <span class="break-words leading-snug">{{ activeQueue.jamPraktek }}</span>
                </div>
                <div class="flex items-center gap-1.5 min-w-0">
                  <svg class="w-3.5 h-3.5 text-[#1F1A1D] shrink-0" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <path d="M18 20V6a2 2 0 0 0-2-2H8a2 2 0 0 0-2 2v14" />
                    <path d="M2 20h20" />
                  </svg>
                  <span class="break-words leading-snug">{{ activeQueue.lokasiRuang }}</span>
                </div>
              </div>
            </div>
          </div>
        </div>

        <!-- TAMPILAN 3: JIKA SUDAH GANTI HARI & TIDAK ADA JADWAL HARI INI (TAMPILAN SELESAI HILANG) -->
        <div
          v-else
          class="bg-white rounded-[20px] p-5 border border-[#F2CEDD] text-center flex flex-col items-center justify-center shadow-[0_2px_12px_rgba(109,49,79,0.04)] animate-in fade-in duration-300"
        >
          <div class="w-12 h-12 rounded-full bg-[#FFF5F9] border border-[#F8D6E6] flex items-center justify-center text-[#6D314F] mb-2.5">
            <svg class="w-6 h-6" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
              <rect x="3" y="4" width="18" height="18" rx="2" ry="2" />
              <line x1="16" y1="2" x2="16" y2="6" />
              <line x1="8" y1="2" x2="8" y2="6" />
              <line x1="3" y1="10" x2="21" y2="10" />
            </svg>
          </div>
          <h3 class="text-[15px] font-extrabold text-[#1F1A1D] m-0">Tidak Ada Antrean Hari Ini</h3>
          <p class="text-[12px] text-[#7E7379] mt-1 mb-3.5 leading-relaxed max-w-[280px]">
            Pemeriksaan hari sebelumnya telah selesai. Anda belum memiliki jadwal antrean aktif untuk hari ini.
          </p>
          <RouterLink
            to="/booking"
            class="inline-flex items-center gap-1.5 px-4 py-2 rounded-xl bg-[#6D314F] hover:bg-[#58253E] text-white text-[12px] font-bold no-underline transition-all shadow-xs cursor-pointer"
          >
            <svg class="w-3.5 h-3.5" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5">
              <line x1="12" y1="5" x2="12" y2="19" />
              <line x1="5" y1="12" x2="19" y2="12" />
            </svg>
            <span>Daftar / Buat Janji Temu</span>
          </RouterLink>
        </div>
      </section>

      <!-- 3. Bagian: Jadwal Mendatang -->
      <section v-if="hasUpcomingSchedule" class="flex flex-col">
        <h2 class="text-[17px] font-extrabold text-[#1F1A1D] tracking-[-0.2px] mb-2.5">Jadwal Mendatang</h2>

        <!-- Outer Card Soft Pink (Kontras Lebih Jelas) -->
        <div class="bg-[#FBCDE4] rounded-[20px] p-[13px] flex flex-col gap-[10px] shadow-[0_2px_12px_rgba(109,49,79,0.04)]">
          <!-- Top Bar: Tanggal & Tiket -->
          <div class="bg-white rounded-[10px] px-3.5 py-2 flex flex-wrap justify-between items-center gap-x-2 gap-y-1 shadow-[0_1px_4px_rgba(0,0,0,0.02)]">
            <div class="flex items-center gap-1.5 min-w-0 text-[11px] font-bold text-[#1F1A1D]">
              <svg class="w-3.5 h-3.5 text-[#1F1A1D] shrink-0" viewBox="0 0 24 24" fill="currentColor">
                <path d="M19 4h-1V2h-2v2H8V2H6v2H5c-1.11 0-1.99.9-1.99 2L3 20a2 2 0 0 0 2 2h14c1.1 0 2-.9 2-2V6c0-1.1-.9-2-2-2zm0 16H5V9h14v11z" />
              </svg>
              <span class="break-words">{{ upcomingSchedule.tanggal }} • {{ upcomingSchedule.jam }}</span>
            </div>
            <span class="text-[11px] font-extrabold text-[#1F1A1D] shrink-0">Tiket: {{ upcomingSchedule.nomorAntrean }}</span>
          </div>

          <!-- Middle Box: Detail Dokter & Lokasi -->
          <div class="bg-white rounded-[14px] p-[12px_14px] shadow-[0_1px_4px_rgba(0,0,0,0.02)] flex items-start gap-3">
            <div class="w-[54px] h-[54px] rounded-[10px] bg-[#D9D9D9] shrink-0 flex items-center justify-center overflow-hidden">
              <svg viewBox="0 0 24 24" fill="#A89DA4" class="w-8 h-8">
                <path d="M12 12c2.21 0 4-1.79 4-4s-1.79-4-4-4-4 1.79-4 4 1.79 4 4 4zm0 2c-2.67 0-8 1.34-8 4v2h16v-2c0-2.66-5.33-4-8-4z"/>
              </svg>
            </div>
            <div class="flex-1 min-w-0">
              <h4 class="text-[13.5px] font-extrabold text-[#1F1A1D] leading-snug break-words m-0">{{ upcomingSchedule.dokter }}</h4>
              <p class="text-[11px] font-semibold text-[#8C4B6A] mt-0.5 mb-2 leading-snug break-words m-0">{{ upcomingSchedule.poli }}</p>
              <div class="flex flex-wrap items-center gap-x-4 gap-y-1.5 text-[11px] font-semibold text-[#1F1A1D]">
                <div class="flex items-center gap-1.5 min-w-0">
                  <svg class="w-3.5 h-3.5 text-[#1F1A1D] shrink-0" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <circle cx="12" cy="12" r="10" />
                    <polyline points="12 6 12 12 16 14" />
                  </svg>
                  <span class="break-words leading-snug">{{ upcomingSchedule.jamPraktek }}</span>
                </div>
                <div class="flex items-center gap-1.5 min-w-0">
                  <svg class="w-3.5 h-3.5 text-[#1F1A1D] shrink-0" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <path d="M18 20V6a2 2 0 0 0-2-2H8a2 2 0 0 0-2 2v14" />
                    <path d="M2 20h20" />
                  </svg>
                  <span class="break-words leading-snug">{{ upcomingSchedule.lokasiRuang }}</span>
                </div>
              </div>
            </div>
          </div>

          <!-- Bottom Row: Dua Tombol Aksi (Ubah Jadwal & Rincian Tiket) -->
          <div class="grid grid-cols-2 gap-[10px]">
            <button
              type="button"
              @click="openRescheduleModal"
              class="bg-white rounded-[10px] py-[10px] px-3 flex items-center justify-center gap-1.5 text-[12px] font-bold text-[#1F1A1D] shadow-[0_1px_4px_rgba(0,0,0,0.02)] hover:bg-gray-50 active:scale-[0.985] transition-all cursor-pointer"
            >
              <svg class="w-4 h-4 text-[#1F1A1D]" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <rect x="3" y="4" width="18" height="18" rx="2" ry="2" />
                <line x1="16" y1="2" x2="16" y2="6" />
                <line x1="8" y1="2" x2="8" y2="6" />
                <line x1="3" y1="10" x2="21" y2="10" />
                <path d="M8 14h.01M12 14h.01M16 14h.01M8 18h.01M12 18h.01" />
              </svg>
              <span>Ubah Jadwal</span>
            </button>

            <button
              type="button"
              @click="openTicketDetails(upcomingSchedule)"
              class="bg-white rounded-[10px] py-[10px] px-3 flex items-center justify-center gap-1.5 text-[12px] font-bold text-[#1F1A1D] shadow-[0_1px_4px_rgba(0,0,0,0.02)] hover:bg-gray-50 active:scale-[0.985] transition-all cursor-pointer"
            >
              <svg class="w-4 h-4 text-[#1F1A1D]" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z" />
                <polyline points="14 2 14 8 20 8" />
                <line x1="16" y1="13" x2="8" y2="13" />
                <line x1="16" y1="17" x2="8" y2="17" />
              </svg>
              <span>Rincian Tiket</span>
            </button>
          </div>
        </div>
      </section>

      <!-- 4. Bagian Aksi Cepat -->
      <section class="flex flex-col gap-[10px]">
        <div class="flex flex-col gap-0.5">
          <h2 class="text-[16px] font-extrabold text-[#1F1A1D] m-0 tracking-[-0.2px]">Aksi Cepat</h2>
          <p class="text-[12px] text-[#4A3B42] m-0">Pilihan layanan utama untuk pasien</p>
        </div>

        <div class="grid grid-cols-2 gap-3">
          <!-- Kartu 1: Buat Janji Temu -->
          <div
            @click="router.push('/booking')"
            class="bg-white rounded-[14px] p-[14px] shadow-[0_2px_12px_rgba(109,49,79,0.04)] flex flex-col cursor-pointer transition-all duration-150 hover:-translate-y-0.5 hover:shadow-[0_4px_16px_rgba(109,49,79,0.08)]"
          >
            <div class="w-[38px] h-[38px] rounded-[10px] bg-[#FBCDE4] flex items-center justify-center mb-3">
              <svg viewBox="0 0 24 24" class="w-[18px] h-[18px]" fill="none" stroke="#6D314F" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <rect x="3" y="4" width="18" height="18" rx="2" ry="2" />
                <line x1="16" y1="2" x2="16" y2="6" />
                <line x1="8" y1="2" x2="8" y2="6" />
                <line x1="3" y1="10" x2="21" y2="10" />
                <line x1="12" y1="13" x2="12" y2="17" />
                <line x1="10" y1="15" x2="14" y2="15" />
              </svg>
            </div>
            <h3 class="text-[13px] font-extrabold text-[#1F1A1D] mb-0.5">Buat Janji Temu</h3>
            <p class="text-[11.5px] text-[#7E7379] m-0 leading-[1.3]">Pilih dokter &amp; kuota</p>
          </div>

          <!-- Kartu 2: Riwayat Medis -->
          <div
            @click="router.push('/riwayat')"
            class="bg-white rounded-[14px] p-[14px] shadow-[0_2px_12px_rgba(109,49,79,0.04)] flex flex-col cursor-pointer transition-all duration-150 hover:-translate-y-0.5 hover:shadow-[0_4px_16px_rgba(109,49,79,0.08)]"
          >
            <div class="w-[38px] h-[38px] rounded-[10px] bg-[#FBCDE4] flex items-center justify-center mb-3">
              <svg viewBox="0 0 24 24" class="w-[18px] h-[18px]" fill="#1F1A1D">
                <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8l-6-6zm2 16H8v-2h8v2zm0-4H8v-2h8v2zm-3-5V3.5L18.5 9H13z"/>
              </svg>
            </div>
            <h3 class="text-[13px] font-extrabold text-[#1F1A1D] mb-0.5">Riwayat Medis</h3>
            <p class="text-[11.5px] text-[#7E7379] m-0 leading-[1.3]">Hasil periksa &amp; Resep</p>
          </div>
        </div>
      </section>
    </main>

    <!-- Modal Rincian Tiket -->
    <Teleport to="body">
      <div
        v-if="showTicketModal"
        class="fixed inset-0 z-[9990] flex items-center justify-center p-4 bg-black/40 backdrop-blur-xs"
        @click.self="showTicketModal = false"
      >
      <div class="bg-white rounded-[20px] w-full max-w-[360px] p-5 shadow-xl relative animate-in fade-in zoom-in-95 duration-150">
        <div class="flex justify-between items-center mb-4">
          <h3 class="text-[16px] font-extrabold text-[#1F1A1D] m-0">Rincian Tiket Antrean</h3>
          <button
            type="button"
            @click="showTicketModal = false"
            class="w-7 h-7 rounded-full bg-gray-100 hover:bg-gray-200 flex items-center justify-center text-[#1F1A1D] border-0 cursor-pointer text-sm font-bold"
          >
            ✕
          </button>
        </div>

        <div class="bg-[#FBCDE4] rounded-xl p-3.5 text-center mb-4">
          <p class="text-[10px] font-extrabold text-[#1F1A1D] tracking-wider uppercase mb-1 m-0">NOMOR TIKET</p>
          <p class="text-[28px] font-extrabold text-[#6D314F] leading-none m-0">{{ selectedTicket?.nomorAntrean }}</p>
          <div v-if="selectedTicket?.kodeRegistrasi && selectedTicket.kodeRegistrasi !== '-'" class="flex justify-center my-3">
            <QrCodeDisplay :value="selectedTicket.kodeRegistrasi" :size="128" />
          </div>
          <p class="text-[11px] font-mono text-[#7E7379] mt-1.5 m-0 break-all">{{ selectedTicket?.kodeRegistrasi }}</p>
        </div>

        <div class="space-y-2.5 text-xs border-y border-gray-100 py-3 mb-4">
          <div v-if="selectedTicket?.tanggal && selectedTicket.tanggal !== '-'" class="flex justify-between items-start gap-3">
            <span class="text-[#7E7379] shrink-0">Tanggal</span>
            <span class="font-bold text-[#1F1A1D] text-right break-words min-w-0">{{ selectedTicket?.tanggal }}</span>
          </div>
          <div class="flex justify-between items-start gap-3">
            <span class="text-[#7E7379] shrink-0">Dokter</span>
            <span class="font-bold text-[#1F1A1D] text-right break-words min-w-0">{{ selectedTicket?.dokter }}</span>
          </div>
          <div class="flex justify-between items-start gap-3">
            <span class="text-[#7E7379] shrink-0">Poli</span>
            <span class="font-bold text-[#1F1A1D] text-right break-words min-w-0">{{ selectedTicket?.poli }}</span>
          </div>
          <div class="flex justify-between items-start gap-3">
            <span class="text-[#7E7379] shrink-0">Waktu Praktek</span>
            <span class="font-bold text-[#1F1A1D] text-right break-words min-w-0">{{ selectedTicket?.jamPraktek || selectedTicket?.jam }}</span>
          </div>
          <div class="flex justify-between items-start gap-3">
            <span class="text-[#7E7379] shrink-0">Lokasi Ruang</span>
            <span class="font-bold text-[#1F1A1D] text-right break-words min-w-0">{{ selectedTicket?.lokasiRuang }}</span>
          </div>
        </div>

        <div class="grid grid-cols-2 gap-2.5">
          <button
            type="button"
            @click="downloadTicketCard"
            :disabled="isDownloadingTicket"
            class="w-full bg-[#6D314F] hover:bg-[#55233C] text-white font-bold py-2.5 px-3 rounded-xl text-xs transition-colors cursor-pointer flex items-center justify-center gap-1.5 border-0 disabled:opacity-65 disabled:cursor-not-allowed"
          >
            <svg class="w-4 h-4 shrink-0" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">
              <path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4" />
              <polyline points="7 10 12 15 17 10" />
              <line x1="12" y1="15" x2="12" y2="3" />
            </svg>
            <span>{{ isDownloadingTicket ? 'Mengunduh...' : 'Download Tiket' }}</span>
          </button>

          <button
            type="button"
            @click="showTicketModal = false"
            class="w-full bg-[#FCE3EE] hover:bg-[#F8D6E6] text-[#6D314F] font-bold py-2.5 px-3 rounded-xl text-xs transition-colors cursor-pointer border-0"
          >
            Tutup
          </button>
        </div>
      </div>
      </div>
    </Teleport>

    <!-- Modal Ubah Jadwal Booking di Halaman Beranda -->
    <Teleport to="body">
      <div
        v-if="isRescheduleModalOpen"
        class="fixed inset-0 z-[9990] flex items-center justify-center p-4 bg-black/50 backdrop-blur-[2px]"
        @click.self="closeRescheduleModal"
      >
        <div class="bg-white rounded-[22px] border border-[#F2CEDD] p-5 w-full max-w-[370px] shadow-[0_16px_40px_rgba(109,49,79,0.22)] flex flex-col box-border">
          <div class="flex items-center justify-between pb-3 border-b border-gray-100 mb-3">
            <div class="flex items-center gap-2">
              <div class="w-8 h-8 rounded-lg bg-[#FCE4EC] text-[#6D314F] flex items-center justify-center">
                <svg class="w-4 h-4" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">
                  <rect x="3" y="4" width="18" height="18" rx="2" ry="2" />
                  <line x1="16" y1="2" x2="16" y2="6" />
                  <line x1="8" y1="2" x2="8" y2="6" />
                  <line x1="3" y1="10" x2="21" y2="10" />
                </svg>
              </div>
              <h3 class="text-[15px] font-extrabold text-[#1F1A1D] m-0">Ubah Jadwal Kunjungan</h3>
            </div>
            <button
              type="button"
              @click="closeRescheduleModal"
              class="w-7 h-7 rounded-full bg-gray-100 text-gray-500 hover:bg-gray-200 flex items-center justify-center cursor-pointer border-0"
            >
              ✕
            </button>
          </div>

          <!-- Info Dokter & Poli -->
          <div class="bg-[#FFF5F9] rounded-xl p-3 border border-[#F8D6E6] mb-3.5">
            <p class="text-[11px] font-bold text-[#8C4B6A] uppercase tracking-wide m-0 mb-1">DOKTER &amp; POLIKLINIK</p>
            <p class="text-[13px] font-extrabold text-[#1F1A1D] m-0 leading-tight">{{ selectedRescheduleOption?.dokterNama || upcomingSchedule.dokter }}</p>
            <p class="text-[11.5px] text-[#6D314F] font-semibold m-0 mt-0.5">{{ upcomingSchedule.poli }} • {{ upcomingSchedule.lokasiRuang }}</p>
          </div>

          <!-- Form Ubah Tanggal -->
          <div class="flex flex-col gap-3 mb-4">
            <div>
              <label class="block text-[11.5px] font-bold text-[#1F1A1D] mb-1">Pilih Tanggal Baru</label>
              <input
                type="date"
                v-model="rescheduleForm.tanggal"
                :min="rescheduleMinDate"
                :max="rescheduleMaxDate"
                @change="rescheduleError = ''"
                class="w-full bg-[#FCE3EE]/60 border border-[#F2CEDD] rounded-xl p-2.5 text-[12.5px] font-semibold text-[#1F1A1D] outline-none focus:border-[#6D314F] box-border"
              />
            </div>

            <div>
              <label class="block text-[11.5px] font-bold text-[#1F1A1D] mb-1">Pilih Jam Praktik</label>
              <div class="flex flex-col gap-2">
                <button
                  v-for="opt in rescheduleScheduleOptions"
                  :key="opt.dokterUserId"
                  type="button"
                  @click="selectRescheduleOption(opt)"
                  :class="[
                    'w-full p-2.5 rounded-xl text-[12.5px] font-semibold border transition-all cursor-pointer text-left break-words box-border',
                    String(rescheduleForm.dokterUserId) === String(opt.dokterUserId)
                      ? 'bg-[#6D314F] text-white border-[#6D314F]'
                      : 'bg-white text-[#1F1A1D] border-[#F2CEDD] hover:bg-[#FFF7FA]'
                  ]"
                >
                  {{ opt.label }}
                </button>
              </div>
              <p v-if="isLoadingRescheduleDoctors" class="text-[11px] text-[#7E7379] mt-1.5 mb-0">Memuat jadwal dokter...</p>
            </div>

            <div>
              <label class="block text-[11.5px] font-bold text-[#1F1A1D] mb-1">Alasan Perubahan (Opsional)</label>
              <input
                type="text"
                v-model="rescheduleForm.alasan"
                placeholder="Misal: Bentrok jadwal kerja / keperluan keluarga"
                class="w-full bg-[#FCE3EE]/60 border border-[#F2CEDD] rounded-xl p-2.5 text-[12px] text-[#1F1A1D] outline-none focus:border-[#6D314F] box-border placeholder:text-gray-400"
              />
            </div>
          </div>

          <p v-if="rescheduleError" class="text-[11.5px] font-bold text-[#DC2626] m-0 mb-3">{{ rescheduleError }}</p>

          <!-- Tombol Aksi Modal -->
          <div class="grid grid-cols-2 gap-2.5">
            <button
              type="button"
              @click="closeRescheduleModal"
              :disabled="isRescheduling"
              class="w-full py-2.5 rounded-xl border border-gray-300 bg-white text-gray-700 text-[12.5px] font-bold hover:bg-gray-50 cursor-pointer disabled:opacity-60 disabled:cursor-not-allowed"
            >
              Batal
            </button>
            <button
              type="button"
              @click="saveReschedule"
              :disabled="isRescheduling || isLoadingRescheduleDoctors"
              class="w-full py-2.5 rounded-xl bg-[#6D314F] hover:bg-[#55233C] text-white text-[12.5px] font-bold cursor-pointer border-0 shadow-sm transition-all transform active:scale-95 disabled:opacity-70 disabled:cursor-not-allowed"
            >
              {{ isRescheduling ? 'Menyimpan...' : 'Simpan Perubahan' }}
            </button>
          </div>
        </div>
      </div>
    </Teleport>

    <!-- Bottom Navigation Bar Fixed -->
    <PatientBottomNav />
  </div>
</template>
