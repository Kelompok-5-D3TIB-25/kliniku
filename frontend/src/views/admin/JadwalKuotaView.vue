<script setup>
import { ref, computed, watch, onMounted } from 'vue'
import { useRouter, RouterLink } from 'vue-router'
import api, { adminApi } from '@/services/api'
import AdminLogoutModal from '@/components/AdminLogoutModal.vue'
import logoKliniku from '@/assets/logo-kliniku.png'

const router = useRouter()
const showLogoutModal = ref(false)
const logoLoadError = ref(false)

// Format tanggal hari ini
const formatTodayIndo = () => {
  return new Date().toLocaleDateString('id-ID', {
    weekday: 'long',
    day: 'numeric',
    month: 'short',
    year: 'numeric',
  })
}

// Data Admin Aktif
const adminUser = ref({
  nama: 'Admin Loket',
  role: 'Admin Loket',
  statusSistem: 'Online',
  tanggalHariIni: formatTodayIndo()
})

// Search & Filter State
const searchQuery = ref('')
const selectedPoliFilter = ref('Semua')
const selectedStatusFilter = ref('Semua')
const showFilterDropdown = ref(false)
const currentPage = ref(1)
const itemsPerPage = 6

// Data Master & Jadwal dari API
const poliList = ref([])
const doctorMasterList = ref([])
const doctorSchedules = ref([])
const isLoadingSchedules = ref(false)
const isSavingQuota = ref(false)
const isSubmittingNew = ref(false)
const isDeletingSchedule = ref(false)
const isLoggingOut = ref(false)

// Ekstrak pesan error dari response API
const extractApiError = (err, fallback) => {
  const data = err?.response?.data
  if (data?.errors && typeof data.errors === 'object') {
    const firstErr = Object.values(data.errors).flat()[0]
    if (firstErr) return String(firstErr)
  }
  return data?.message || fallback
}

// Helper format inisial nama dokter
const getDoctorInitials = (name) => {
  if (!name) return 'DR'
  const cleaned = String(name).replace(/drg\.|dr\./gi, '').trim()
  const parts = cleaned.split(/\s+/).filter(Boolean)
  if (parts.length === 0) return 'DR'
  return parts
    .slice(0, 2)
    .map((w) => w[0])
    .join('')
    .toUpperCase()
}

// Helper hitung durasi jam praktik
const formatDurationText = (jamMulai, jamSelesai) => {
  if (!jamMulai || !jamSelesai) return 'Jadwal Poliklinik'
  const [h1, m1] = String(jamMulai).split(':').map(Number)
  const [h2, m2] = String(jamSelesai).split(':').map(Number)
  const mins = h2 * 60 + m2 - (h1 * 60 + m1)
  if (Number.isNaN(mins) || mins <= 0) return 'Jadwal Poliklinik'
  const hours = Math.round((mins / 60) * 10) / 10
  return `Durasi: ${hours} Jam`
}

// Helper mapping status backend ke label UI
const mapJadwalStatusLabel = (status) => {
  if (status === 'cuti') return 'Cuti Resmi'
  if (status === 'tutup') return 'Tutup'
  return 'Aktif'
}

// Muat profil admin, poliklinik, dokter, jadwal, dan antrean hari ini
const fetchSchedules = async () => {
  isLoadingSchedules.value = true
  try {
    const [meRes, poliRes, adminDokterRes, dokterRes, jadwalRes, antreanRes] = await Promise.all([
      api.get('/me').catch(() => null),
      api.get('/polis').catch(() => null),
      adminApi.getDoctors().catch(() => null),
      api.get('/booking/dokter').catch(() => null),
      adminApi.getSchedules(),
      api.get('/loket/antrean-hari-ini').catch(() => null),
    ])

    const me = meRes?.data?.data
    if (me) {
      adminUser.value = {
        ...adminUser.value,
        nama: me.user_nama || 'Admin Loket',
        role: me.profile?.jabatan || 'Admin Loket',
      }
    }

    const rawPolis = Array.isArray(poliRes?.data?.data) ? poliRes.data.data : []
    poliList.value = rawPolis.map((p) => ({
      id: p.poli_id,
      nama: p.poli_nama,
    }))
    if (poliList.value.length > 0 && !newSchedule.value.spesialis) {
      newSchedule.value.spesialis = poliList.value[0].nama
    }

    const rawAdminDokters = Array.isArray(adminDokterRes?.data?.data)
      ? adminDokterRes.data.data
      : (Array.isArray(adminDokterRes?.data?.data?.dokter) ? adminDokterRes.data.data.dokter : [])
    const rawBookingDokters = Array.isArray(dokterRes?.data?.data) ? dokterRes.data.data : []
    const rawDokters = rawAdminDokters.length > 0 ? rawAdminDokters : rawBookingDokters

    doctorMasterList.value = rawDokters.map((d) => ({
      id: d.dokter_user_id,
      nip: d.nip || '',
      nama: d.nama || '-',
      sip: d.sip || '-',
      spesialisasi: d.spesialisasi || '-',
      poliId: d.poli?.poli_id ?? null,
      poliNama: d.poli?.poli_nama || '-',
    }))

    const dokterMap = new Map(doctorMasterList.value.map((d) => [String(d.id), d]))

    // Hitung fallback jumlah antrean terpakai hari ini per nama dokter jika API jadwal belum mengirim kuota_terpakai
    const todayAntreans = Array.isArray(antreanRes?.data?.data?.antrean)
      ? antreanRes.data.data.antrean
      : []
    const usedByDoctorName = {}
    const countedStatuses = ['menunggu_checkin', 'menunggu', 'dipanggil', 'sedang_diperiksa', 'selesai']
    for (const a of todayAntreans) {
      if (!countedStatuses.includes(a.antrean_status)) continue
      const docName = a.dokter?.nama
      if (docName) {
        usedByDoctorName[docName] = (usedByDoctorName[docName] || 0) + 1
      }
    }

    const todayJsDay = new Date().getDay()
    const todayHariAngka = todayJsDay === 0 ? 7 : todayJsDay

    const rawJadwals = Array.isArray(jadwalRes.data?.data?.jadwal)
      ? jadwalRes.data.data.jadwal
      : []

    doctorSchedules.value = rawJadwals.map((j) => {
      const docId = j.dokter?.dokter_user_id || ''
      const masterDoc = dokterMap.get(String(docId))
      const docName = j.dokter?.nama || masterDoc?.nama || '-'
      const statusLabel = mapJadwalStatusLabel(j.status)
      const jamStart = j.jam_mulai ? String(j.jam_mulai).slice(0, 5) : '-'
      const jamEnd = j.jam_selesai ? String(j.jam_selesai).slice(0, 5) : '-'
      const isTodaySchedule = Number(j.hari_angka) === todayHariAngka
      const fallbackTerpakai = j.status === 'aktif' && isTodaySchedule ? (usedByDoctorName[docName] || 0) : 0
      const hasBackendKuotaTerpakai =
        j.kuota_terpakai !== undefined && j.kuota_terpakai !== null && j.kuota_terpakai !== ''
      const kuotaTerpakai = hasBackendKuotaTerpakai ? Number(j.kuota_terpakai) : fallbackTerpakai
      const kuotaMaksimal = Number(j.kuota || 0)
      const sisaKuota =
        j.sisa_kuota !== undefined && j.sisa_kuota !== null && j.sisa_kuota !== ''
          ? Number(j.sisa_kuota)
          : Math.max(0, kuotaMaksimal - kuotaTerpakai)
      const keteranganCuti = j.keterangan_cuti ? String(j.keterangan_cuti) : ''

      return {
        id: j.jadwal_id,
        jadwalId: j.jadwal_id,
        dokterUserId: docId,
        initial: getDoctorInitials(docName),
        nama: docName,
        spesialis: j.dokter?.poli || j.dokter?.spesialisasi || masterDoc?.poliNama || '-',
        sip: j.dokter?.sip
          ? `SIP: ${j.dokter.sip}`
          : (masterDoc?.sip ? `SIP: ${masterDoc.sip}` : `ID: ${docId}`),
        hari: [j.hari_nama || `Hari ${j.hari_angka}`],
        hariAngka: j.hari_angka,
        tanggalReferensi: j.tanggal_referensi || '',
        jam: `${jamStart} - ${jamEnd} WIB`,
        jamMulaiRaw: jamStart,
        jamSelesaiRaw: jamEnd,
        durasi: j.status !== 'aktif' ? 'Jadwal Nonaktif' : formatDurationText(j.jam_mulai, j.jam_selesai),
        kuotaTerpakai,
        sisaKuota,
        kuotaMaksimal,
        rawStatus: j.status,
        status: statusLabel,
        keteranganCuti,
        keteranganStatus: keteranganCuti || (j.status !== 'aktif' ? 'Pendaftaran ditutup otomatis' : ''),
      }
    })
  } catch (err) {
    triggerToast('Gagal Memuat Jadwal', extractApiError(err, 'Tidak dapat memuat jadwal dan kuota dokter dari server.'), 'Error', 'warning')
  } finally {
    isLoadingSchedules.value = false
  }
}

onMounted(() => {
  fetchSchedules()
})

// Statistik Kartu
const totalDokter = computed(() => {
  return new Set(doctorSchedules.value.map((d) => d.dokterUserId).filter(Boolean)).size
})
const dokterAktif = computed(() => {
  return new Set(
    doctorSchedules.value
      .filter((d) => d.status === 'Aktif')
      .map((d) => d.dokterUserId)
      .filter(Boolean)
  ).size
})
const activeFilterCount = computed(() => {
  return (selectedStatusFilter.value !== 'Semua' ? 1 : 0) + (selectedPoliFilter.value !== 'Semua' ? 1 : 0)
})
const totalKuotaTerpakai = computed(() => doctorSchedules.value.reduce((acc, d) => acc + d.kuotaTerpakai, 0))
const totalKuotaMaksimal = computed(() => doctorSchedules.value.reduce((acc, d) => acc + d.kuotaMaksimal, 0))
const persentaseUtilisasi = computed(() => {
  if (totalKuotaMaksimal.value === 0) return 0
  return ((totalKuotaTerpakai.value / totalKuotaMaksimal.value) * 100).toFixed(1)
})

// Filter Data
const filteredList = computed(() => {
  return doctorSchedules.value.filter(item => {
    const q = searchQuery.value.toLowerCase()
    const matchSearch =
      item.nama.toLowerCase().includes(q) ||
      item.spesialis.toLowerCase().includes(q) ||
      item.sip.toLowerCase().includes(q) ||
      item.hari.some((h) => h.toLowerCase().includes(q))

    const matchPoli = selectedPoliFilter.value === 'Semua' || item.spesialis.includes(selectedPoliFilter.value)
    const matchStatus = selectedStatusFilter.value === 'Semua' || item.status === selectedStatusFilter.value

    return matchSearch && matchPoli && matchStatus
  })
})

// Pagination
watch([searchQuery, selectedPoliFilter, selectedStatusFilter], () => {
  currentPage.value = 1
})

const totalPages = computed(() => Math.ceil(filteredList.value.length / itemsPerPage) || 1)
const paginatedList = computed(() => {
  const start = (currentPage.value - 1) * itemsPerPage
  return filteredList.value.slice(start, start + itemsPerPage)
})

// Modal Atur Kuota / Ubah Cuti
const showQuotaModal = ref(false)
const selectedDoctor = ref(null)
const tempQuota = ref(30)
const tempStatus = ref('Aktif')
const tempCutiNote = ref('')

const openQuotaModal = (doc) => {
  selectedDoctor.value = doc
  tempQuota.value = doc.kuotaMaksimal
  tempStatus.value = doc.status === 'Aktif' ? 'Aktif' : 'Cuti Resmi'
  tempCutiNote.value = doc.keteranganCuti || ''
  showQuotaModal.value = true
}

// State Toast Notifikasi
const showToast = ref(false)
const toastTitle = ref('')
const toastMessage = ref('')
const toastTag = ref('')
const toastType = ref('success')
let toastTimer = null

const triggerToast = (title, message, tag = 'Notifikasi', type = 'success') => {
  if (toastTimer) clearTimeout(toastTimer)
  toastTitle.value = title
  toastMessage.value = message
  toastTag.value = tag
  toastType.value = type
  showToast.value = true
  toastTimer = setTimeout(() => {
    showToast.value = false
  }, 3500)
}

// Simpan Perubahan Kuota & Status Cuti -> PUT /admin/jadwal/{id}
const saveQuotaModal = async () => {
  if (!selectedDoctor.value || isSavingQuota.value) return
  const doc = selectedDoctor.value
  const backendStatus = tempStatus.value === 'Cuti Resmi' ? 'cuti' : 'aktif'

  isSavingQuota.value = true
  try {
    const res = await adminApi.updateSchedule(doc.jadwalId, {
      kuota: Number(tempQuota.value),
      status: backendStatus,
      keterangan_cuti: backendStatus === 'cuti'
        ? (String(tempCutiNote.value || '').trim() || null)
        : null,
    })

    showQuotaModal.value = false
    await fetchSchedules()
    triggerToast(
      'Perubahan Jadwal & Kuota Disimpan!',
      res.data?.message || `Berhasil memperbarui jadwal & kuota dokter (${doc.nama}).`,
      'Perubahan Disimpan'
    )
  } catch (err) {
    triggerToast(
      'Gagal Menyimpan Perubahan',
      extractApiError(err, 'Tidak dapat memperbarui jadwal & kuota dokter.'),
      'Error',
      'warning'
    )
  } finally {
    isSavingQuota.value = false
  }
}

// Pilihan Hari Praktik (1 = Senin .. 7 = Minggu) sesuai validasi backend
const hariOptions = [
  { value: 1, label: 'Senin' },
  { value: 2, label: 'Selasa' },
  { value: 3, label: 'Rabu' },
  { value: 4, label: 'Kamis' },
  { value: 5, label: 'Jumat' },
  { value: 6, label: 'Sabtu' },
  { value: 7, label: 'Minggu' },
]

// Modal Tambah Jadwal Baru
const showAddModal = ref(false)
const newSchedule = ref({
  nama: '',
  spesialis: '',
  sip: '',
  nip: '',
  email: '',
  hariAngka: (() => {
    const d = new Date().getDay()
    return d === 0 ? 7 : d
  })(),
  jamMulai: '08:00',
  jamSelesai: '13:00',
  sesi: 'Pagi',
  kuotaMaksimal: 30
})

const matchedExistingDoctor = computed(() => {
  const inputName = String(newSchedule.value.nama || '').trim().toLowerCase()
  if (!inputName) return null
  return (
    doctorMasterList.value.find((d) => d.nama.toLowerCase() === inputName) || null
  )
})

const handleNewDoctorNameInput = () => {
  const matched = matchedExistingDoctor.value
  if (matched) {
    if (matched.poliNama && matched.poliNama !== '-') {
      newSchedule.value.spesialis = matched.poliNama
    }
    if (matched.sip && matched.sip !== '-') {
      newSchedule.value.sip = matched.sip
    }
  }
}

// Tambah Dokter Baru (jika belum ada di master) via POST /admin/dokter lalu Tambah Jadwal via POST /admin/jadwal
const submitNewSchedule = async () => {
  if (isSubmittingNew.value) return

  const namaInput = newSchedule.value.nama.trim()
  if (!namaInput) {
    triggerToast('Nama Belum Diisi', 'Harap pilih atau masukkan nama dokter terlebih dahulu!', 'Peringatan', 'warning')
    return
  }

  const hariAngka = Number(newSchedule.value.hariAngka)
  if (!Number.isInteger(hariAngka) || hariAngka < 1 || hariAngka > 7) {
    triggerToast('Hari Tidak Valid', 'Pilihan hari praktik harus berada pada rentang 1 (Senin) sampai 7 (Minggu).', 'Peringatan', 'warning')
    return
  }

  const inputLower = namaInput.toLowerCase()
  const matchedDoc =
    doctorMasterList.value.find((d) => d.nama.toLowerCase() === inputLower) ||
    doctorMasterList.value.find((d) => d.nama.toLowerCase().includes(inputLower))

  if (!matchedDoc && !newSchedule.value.sip.trim()) {
    triggerToast(
      'Nomor SIP Dokter Wajib Diisi',
      'Untuk menambahkan akun dokter baru, harap isi Nomor SIP dan pilih Poliklinik tujuan.',
      'Validasi Dokter Baru',
      'warning'
    )
    return
  }

  const selectedPoli = poliList.value.find((p) => p.nama === newSchedule.value.spesialis)
  if (!matchedDoc && !selectedPoli?.id) {
    triggerToast('Poliklinik Belum Dipilih', 'Harap pilih poliklinik tujuan untuk dokter baru.', 'Validasi Dokter Baru', 'warning')
    return
  }

  isSubmittingNew.value = true
  try {
    let targetDokterUserId = matchedDoc?.id || ''
    let dokterLabel = matchedDoc?.nama || namaInput

    if (!targetDokterUserId) {
      const doctorPayload = {
        nama: namaInput,
        poli_id: selectedPoli.id,
        sip: newSchedule.value.sip.trim(),
        spesialisasi: selectedPoli.nama,
        kuota_harian: Number(newSchedule.value.kuotaMaksimal) || 25,
      }
      if (newSchedule.value.nip.trim()) {
        doctorPayload.nip = newSchedule.value.nip.trim()
      }
      if (newSchedule.value.email.trim()) {
        doctorPayload.email = newSchedule.value.email.trim()
      }

      const docRes = await adminApi.createDoctor(doctorPayload)
      const createdDoc = docRes.data?.data
      targetDokterUserId = createdDoc?.dokter_user_id || ''
      dokterLabel = createdDoc?.nama || dokterLabel

      if (!targetDokterUserId) {
        throw new Error('Server tidak mengembalikan dokter_user_id setelah membuat akun dokter.')
      }
    }

    const res = await adminApi.createSchedule({
      dokter_user_id: targetDokterUserId,
      hari: hariAngka,
      jam_mulai: newSchedule.value.jamMulai,
      jam_selesai: newSchedule.value.jamSelesai,
      kuota: Number(newSchedule.value.kuotaMaksimal),
      status: 'aktif',
    })

    showAddModal.value = false
    newSchedule.value.nama = ''
    newSchedule.value.sip = ''
    newSchedule.value.nip = ''
    newSchedule.value.email = ''
    await fetchSchedules()
    triggerToast(
      'Jadwal Dokter Berhasil Ditambahkan!',
      res.data?.message || `Berhasil menambahkan jadwal dokter (${dokterLabel}).`,
      'Jadwal Ditambahkan'
    )
  } catch (err) {
    triggerToast(
      'Gagal Menambah Jadwal',
      extractApiError(err, 'Tidak dapat menambahkan dokter atau jadwal praktik dokter.'),
      'Error',
      'warning'
    )
  } finally {
    isSubmittingNew.value = false
  }
}

// State Pop Up Konfirmasi Hapus Jadwal Dokter
const showDeleteConfirmModal = ref(false)
const scheduleToDelete = ref(null)

const openDeleteConfirmModal = (doc) => {
  scheduleToDelete.value = doc
  showDeleteConfirmModal.value = true
}

const cancelDeleteSchedule = () => {
  showDeleteConfirmModal.value = false
  scheduleToDelete.value = null
}

// Hapus Jadwal -> DELETE /admin/jadwal/{id}
const confirmDeleteSchedule = async () => {
  if (!scheduleToDelete.value || isDeletingSchedule.value) return
  const doc = scheduleToDelete.value
  isDeletingSchedule.value = true

  try {
    const res = await api.delete(`/admin/jadwal/${doc.jadwalId}`)
    showDeleteConfirmModal.value = false
    scheduleToDelete.value = null
    await fetchSchedules()
    triggerToast(
      'Jadwal Dokter Dihapus!',
      res.data?.message || `Berhasil menghapus jadwal dokter (${doc.nama}).`,
      'Jadwal Dihapus',
      'warning'
    )
  } catch (err) {
    showDeleteConfirmModal.value = false
    scheduleToDelete.value = null
    triggerToast(
      'Gagal Menghapus Jadwal',
      extractApiError(err, 'Jadwal tidak dapat dihapus karena masih memiliki antrean aktif.'),
      'Error',
      'warning'
    )
  } finally {
    isDeletingSchedule.value = false
  }
}

// Refresh Live dari Server
const isRefreshing = ref(false)
const refreshLive = async () => {
  if (isRefreshing.value) return
  isRefreshing.value = true
  await fetchSchedules()
  isRefreshing.value = false
  triggerToast(
    'Sinkronisasi Kuota Berhasil!',
    'Data jadwal dan kuota dokter berhasil diperbarui dari server.',
    'Sinkronisasi Kuota'
  )
}

// Logout Admin -> POST /logout
const handleLogout = () => {
  showLogoutModal.value = true
}

const confirmLogout = async () => {
  if (isLoggingOut.value) return
  isLoggingOut.value = true
  try {
    await api.post('/logout')
  } catch (e) {
    // Tetap bersihkan sesi lokal
  } finally {
    isLoggingOut.value = false
    showLogoutModal.value = false
    localStorage.removeItem('token')
    localStorage.removeItem('role')
    localStorage.removeItem('kliniku_active_user')
    router.push('/login/admin-dokter')
  }
}
</script>

<template>
  <div class="min-h-screen w-full bg-[#FFF7FA] text-[#1F1A1D] flex font-sans">
    <!-- ============================================== -->
    <!-- 1. SIDEBAR KIRI ADMIN -->
    <!-- ============================================== -->
    <aside class="w-[240px] shrink-0 bg-[#FFF7FA] border-r border-[#F2CEDD] min-h-screen p-5 flex flex-col justify-between box-border">
      <div class="flex flex-col gap-6">
        <!-- Logo KLINIKU ADMIN LOKET -->
        <div class="flex items-center gap-2.5">
          <img
            v-if="!logoLoadError"
            :src="logoKliniku"
            alt="Logo KLINIKU"
            class="h-[30px] w-auto object-contain shrink-0"
            @error="logoLoadError = true"
          />
          <svg
            v-else
            class="w-[30px] h-[30px] shrink-0"
            viewBox="0 0 32 32"
            fill="none"
          >
            <rect width="32" height="32" rx="8" fill="#F8D6E6" />
            <path d="M16 6v20M6 16h20" stroke="#6D314F" stroke-width="4" stroke-linecap="round" />
          </svg>
          <div class="flex flex-col">
            <span class="text-[16px] font-extrabold tracking-[0.5px] text-[#1F1A1D] leading-tight">KLINIKU</span>
            <span class="text-[10px] font-bold text-[#6D314F] tracking-wider uppercase leading-none mt-0.5">Admin Loket</span>
          </div>
        </div>

        <!-- Status Sistem (Online) -->
        <div class="flex items-center justify-between px-1 text-[12px] text-[#55464D]">
          <span>Status Loket</span>
          <span class="inline-flex items-center gap-1.5 font-bold text-[#1F1A1D]">
            <span class="w-2 h-2 rounded-full bg-[#6D314F]"></span>
            <span>{{ adminUser.statusSistem }}</span>
          </span>
        </div>

        <!-- Menu Navigasi Utama -->
        <nav class="flex flex-col gap-1.5">
          <!-- Dashboard Loket / Beranda -->
          <RouterLink
            to="/admin"
            class="w-full flex items-center gap-3 px-3.5 py-2.5 rounded-[12px] text-[13px] font-semibold text-left transition-all no-underline text-[#55464D] hover:bg-[#FCE4EC] hover:text-[#6D314F]"
          >
            <svg class="w-4 h-4 shrink-0" viewBox="0 0 24 24" fill="currentColor">
              <path d="M10 20v-6h4v6h5v-8h3L12 3 2 12h3v8z" />
            </svg>
            <span>Beranda</span>
          </RouterLink>

          <!-- Loket Pendaftaran -->
          <RouterLink
            to="/admin/pendaftaran"
            class="w-full flex items-center gap-3 px-3.5 py-2.5 rounded-[12px] text-[13px] font-semibold text-left transition-all no-underline text-[#55464D] hover:bg-[#FCE4EC] hover:text-[#6D314F]"
          >
            <svg class="w-4 h-4 shrink-0" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2" />
              <circle cx="9" cy="7" r="4" />
              <line x1="19" y1="8" x2="19" y2="14" />
              <line x1="22" y1="11" x2="16" y2="11" />
            </svg>
            <span>Loket Pendaftaran Pasien Walk-In</span>
          </RouterLink>

          <!-- Jadwal & Kuota Dokter (Aktif) -->
          <button
            type="button"
            class="w-full flex items-center gap-3 px-3.5 py-2.5 rounded-[12px] text-[13px] font-bold text-left transition-all cursor-default border-0 bg-[#6D314F] text-white shadow-sm"
          >
            <svg class="w-4 h-4 shrink-0" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <rect x="3" y="4" width="18" height="18" rx="2" ry="2" />
              <line x1="16" y1="2" x2="16" y2="6" />
              <line x1="8" y1="2" x2="8" y2="6" />
              <line x1="3" y1="10" x2="21" y2="10" />
            </svg>
            <span>Jadwal &amp; Kuota Dokter</span>
          </button>

          <!-- Laporan Kunjungan -->
          <button
            type="button"
            @click="router.push('/admin/laporan')"
            class="w-full flex items-center gap-3 px-3.5 py-2.5 rounded-[12px] text-[13px] font-semibold text-left transition-all cursor-pointer border-0 bg-transparent text-[#55464D] hover:bg-[#FCE4EC] hover:text-[#6D314F]"
          >
            <svg class="w-4 h-4 shrink-0" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z" />
              <polyline points="14 2 14 8 20 8" />
              <line x1="16" y1="13" x2="8" y2="13" />
              <line x1="16" y1="17" x2="8" y2="17" />
              <polyline points="10 9 9 9 8 9" />
            </svg>
            <span>Laporan Kunjungan</span>
          </button>
        </nav>
      </div>

      <!-- Bottom Sidebar Menu: Keluar -->
      <div class="flex flex-col gap-1 pt-4 border-t border-[#F2CEDD]">
        <button
          type="button"
          @click="handleLogout"
          class="w-full flex items-center gap-3 px-3.5 py-2 rounded-[10px] text-[13px] font-semibold text-[#DC2626] hover:bg-rose-50 text-left transition-all cursor-pointer border-0 bg-transparent"
        >
          <svg class="w-4 h-4 text-[#DC2626]" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
            <path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4" />
            <polyline points="16 17 21 12 16 7" />
            <line x1="21" y1="12" x2="9" y2="12" />
          </svg>
          <span>Keluar</span>
        </button>
      </div>
    </aside>

    <!-- ============================================== -->
    <!-- 2. KONTEN UTAMA MANAJEMEN JADWAL & KUOTA DOKTER -->
    <!-- ============================================== -->
    <div class="flex-1 flex flex-col min-w-0">
      <!-- 2.1 Top Bar Header: Tanggal & Profil Admin -->
      <header class="w-full bg-transparent px-6 lg:px-8 py-4 flex items-center justify-end gap-3 box-border">

        <!-- Profil Admin Pill -->
        <div class="flex items-center gap-2.5 bg-white border border-[#F2CEDD] rounded-full px-3 py-1.5 shadow-2xs shrink-0">
          <div class="w-7 h-7 rounded-full bg-[#6D314F] text-white flex items-center justify-center font-bold text-[11px]">
            <svg class="w-4 h-4 text-white" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2" />
              <circle cx="12" cy="7" r="4" />
            </svg>
          </div>
          <span class="text-[13px] font-extrabold text-[#1F1A1D] pr-1">{{ adminUser.nama }}</span>
        </div>
      </header>

      <!-- 2.2 Konten Utama Halaman -->
      <main class="flex-1 px-6 lg:px-8 pb-10 flex flex-col gap-6 box-border">
        <!-- Title & Tombol Tambah Jadwal Baru -->
        <section class="flex flex-col md:flex-row md:items-center justify-between gap-4">
          <div>
            <h1 class="text-[22px] md:text-[24px] font-black text-[#1F1A1D] m-0 tracking-tight">
              Manajemen Jadwal dan Kuota Dokter
            </h1>
          </div>

          <!-- Aksi Kanan: Refresh & + Tambah Jadwal Baru -->
          <div class="flex items-center gap-2.5 shrink-0">
            <button
              type="button"
              @click="refreshLive"
              title="Perbarui Sinkronisasi"
              class="w-10 h-10 rounded-xl bg-white border border-[#F2CEDD] flex items-center justify-center text-[#6D314F] hover:bg-[#FDEBF3] transition-colors cursor-pointer shadow-xs"
            >
              <svg
                class="w-4 h-4"
                :class="{ 'animate-spin': isRefreshing }"
                viewBox="0 0 24 24"
                fill="none"
                stroke="currentColor"
                stroke-width="2.2"
                stroke-linecap="round"
                stroke-linejoin="round"
              >
                <path d="M23 4v6h-6" />
                <path d="M1 20v-6h6" />
                <path d="M3.51 9a9 9 0 0 1 14.85-3.36L23 10M1 14l4.64 4.36A9 9 0 0 0 20.49 15" />
              </svg>
            </button>

            <button
              type="button"
              @click="showAddModal = true"
              class="bg-[#6D314F] hover:bg-[#55233C] text-white px-4 py-2.5 rounded-[12px] font-bold text-[13px] flex items-center gap-2 transition-all cursor-pointer border-0 shadow-sm"
            >
              <svg class="w-4 h-4 text-white" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2">
                <rect x="3" y="4" width="18" height="18" rx="2" ry="2" />
                <line x1="16" y1="2" x2="16" y2="6" />
                <line x1="8" y1="2" x2="8" y2="6" />
                <line x1="12" y1="11" x2="12" y2="17" />
                <line x1="9" y1="14" x2="15" y2="14" />
              </svg>
              <span>+ Tambah Jadwal Baru</span>
            </button>
          </div>
        </section>

        <!-- 2 Kartu Metrik Utama -->
        <section class="grid grid-cols-1 md:grid-cols-2 gap-5">
          <!-- Card 1: Dokter Spesialis Terjadwal -->
          <div class="bg-white rounded-[18px] p-5 border border-[#F4E2EB] shadow-[0_2px_12px_rgba(109,49,79,0.03)] flex flex-col justify-between">
            <div class="flex items-center justify-between">
              <span class="text-[12px] font-medium text-[#7E7379]">Dokter Spesialis Terjadwal</span>
              <div class="w-9 h-9 rounded-full bg-[#FFF0F5] text-[#6D314F] flex items-center justify-center">
                <svg class="w-4 h-4 text-[#6D314F]" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                  <path d="M4.8 2.3A.3.3 0 1 0 5 2H4a2 2 0 0 0-2 2v5a6 6 0 0 0 6 6v0a6 6 0 0 0 6-6V4a2 2 0 0 0-2-2h-1a.2.2 0 1 0 .3.3" />
                  <path d="M8 15v1a6 6 0 0 0 6 6v0a6 6 0 0 0 6-6v-4" />
                  <circle cx="20" cy="10" r="2" />
                </svg>
              </div>
            </div>

            <div class="mt-3">
              <div class="flex items-baseline gap-1.5">
                <span class="text-[34px] font-black text-[#1F1A1D] leading-none">{{ totalDokter }}</span>
                <span class="text-[13px] font-bold text-[#55464D]">Dokter</span>
              </div>
              <span class="text-[11.5px] font-semibold text-[#6D314F] block mt-1.5">
                {{ dokterAktif }} Aktif Praktik
              </span>
            </div>
          </div>

          <!-- Card 2: Total Kuota Hari Ini -->
          <div class="bg-white rounded-[18px] p-5 border border-[#F4E2EB] shadow-[0_2px_12px_rgba(109,49,79,0.03)] flex flex-col justify-between">
            <div class="flex items-center justify-between">
              <span class="text-[12px] font-medium text-[#7E7379]">Total Kuota Hari Ini</span>
              <div class="w-9 h-9 rounded-full bg-[#FFF0F5] text-[#6D314F] flex items-center justify-center">
                <svg class="w-4 h-4 text-[#6D314F]" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                  <path d="M21.21 15.89A10 10 0 1 1 8 2.83" />
                  <path d="M22 12A10 10 0 0 0 12 2v10z" />
                </svg>
              </div>
            </div>

            <div class="mt-3">
              <div class="flex items-baseline justify-between">
                <div class="flex items-baseline gap-1.5">
                  <span class="text-[34px] font-black text-[#1F1A1D] leading-none">{{ totalKuotaTerpakai }}</span>
                  <span class="text-[13px] font-bold text-[#7E7379]">/ {{ totalKuotaMaksimal }} Slot</span>
                </div>
                <span class="text-[14px] font-extrabold text-[#1F1A1D]">{{ persentaseUtilisasi }}%</span>
              </div>

              <!-- Progress Bar -->
              <div class="w-full h-2.5 bg-[#FDEBF3] rounded-full overflow-hidden mt-3">
                <div
                  class="h-full bg-[#6D314F] rounded-full transition-all duration-500"
                  :style="{ width: `${persentaseUtilisasi}%` }"
                ></div>
              </div>
            </div>
          </div>
        </section>

        <!-- Search & Filter Bar -->
        <section class="flex flex-col sm:flex-row items-center justify-between gap-3 relative">
          <!-- Input Search -->
          <div class="relative w-full sm:max-w-md">
            <span class="absolute inset-y-0 left-3.5 flex items-center pointer-events-none text-[#7E7379]">
              <svg class="w-4 h-4" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2">
                <circle cx="11" cy="11" r="8" />
                <line x1="21" y1="21" x2="16.65" y2="16.65" />
              </svg>
            </span>
            <input
              v-model="searchQuery"
              type="text"
              placeholder="Cari dokter, spesialisasi, atau poli (Ctrl+F)..."
              class="w-full bg-white border border-[#F2CEDD] rounded-[14px] pl-10 pr-4 py-2.5 text-[12.5px] text-[#1F1A1D] outline-none shadow-xs focus:border-[#6D314F] transition-colors"
            />
          </div>

          <!-- Tombol Filter Jadwal -->
          <div class="relative w-full sm:w-auto">
            <button
              type="button"
              @click="showFilterDropdown = !showFilterDropdown"
              class="w-full sm:w-auto bg-white border border-[#F2CEDD] rounded-[14px] px-4 py-2.5 text-[12.5px] font-bold text-[#55464D] hover:bg-[#FFF7FA] flex items-center justify-center gap-2 shadow-xs cursor-pointer transition-colors"
            >
              <svg class="w-4 h-4 text-[#6D314F]" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <line x1="4" y1="21" x2="4" y2="14" />
                <line x1="4" y1="10" x2="4" y2="3" />
                <line x1="12" y1="21" x2="12" y2="12" />
                <line x1="12" y1="8" x2="12" y2="3" />
                <line x1="20" y1="21" x2="20" y2="16" />
                <line x1="20" y1="12" x2="20" y2="3" />
                <line x1="1" y1="14" x2="7" y2="14" />
                <line x1="9" y1="8" x2="15" y2="8" />
                <line x1="17" y1="16" x2="23" y2="16" />
              </svg>
              <span>Filter Jadwal</span>
              <span
                v-if="activeFilterCount > 0"
                class="w-5 h-5 rounded-full bg-[#FCE4EC] text-[#6D314F] text-[11px] font-bold flex items-center justify-center"
              >
                {{ activeFilterCount }}
              </span>
            </button>

            <!-- Dropdown Filter Popover -->
            <div
              v-if="showFilterDropdown"
              class="absolute right-0 mt-2 w-64 bg-white border border-[#F2CEDD] rounded-[16px] shadow-lg p-4 z-20 flex flex-col gap-3"
            >
              <div>
                <span class="text-[11px] font-bold uppercase text-[#7E7379] block mb-1">Status Kehadiran</span>
                <div class="relative flex items-center">
                  <select
                    v-model="selectedStatusFilter"
                    class="w-full appearance-none bg-[#FFF7FA] border border-[#F2CEDD] rounded-[10px] pl-3 pr-8 py-1.5 text-[12px] text-[#1F1A1D] outline-none cursor-pointer"
                  >
                    <option value="Semua">Semua Status</option>
                    <option value="Aktif">Aktif Praktik</option>
                    <option value="Cuti Resmi">Cuti Resmi</option>
                  </select>
                  <div class="pointer-events-none absolute right-2.5 top-1/2 -translate-y-1/2 flex items-center text-[#6D314F]">
                    <svg class="w-3.5 h-3.5" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                      <polyline points="6 9 12 15 18 9" />
                    </svg>
                  </div>
                </div>
              </div>

              <div>
                <span class="text-[11px] font-bold uppercase text-[#7E7379] block mb-1">Poli Spesialis</span>
                <div class="relative flex items-center">
                  <select
                    v-model="selectedPoliFilter"
                    class="w-full appearance-none bg-[#FFF7FA] border border-[#F2CEDD] rounded-[10px] pl-3 pr-8 py-1.5 text-[12px] text-[#1F1A1D] outline-none cursor-pointer"
                  >
                    <option value="Semua">Semua Poliklinik</option>
                    <option v-for="p in poliList" :key="p.id" :value="p.nama">{{ p.nama }}</option>
                  </select>
                  <div class="pointer-events-none absolute right-2.5 top-1/2 -translate-y-1/2 flex items-center text-[#6D314F]">
                    <svg class="w-3.5 h-3.5" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                      <polyline points="6 9 12 15 18 9" />
                    </svg>
                  </div>
                </div>
              </div>

              <button
                type="button"
                @click="selectedStatusFilter = 'Semua'; selectedPoliFilter = 'Semua'; showFilterDropdown = false"
                class="text-[11px] text-[#6D314F] font-bold underline cursor-pointer bg-transparent border-0 text-left mt-1"
              >
                Reset Filter
              </button>
            </div>
          </div>
        </section>

        <!-- Tabel Daftar Jadwal & Alokasi Kuota -->
        <section class="bg-white rounded-[18px] border border-[#F4E2EB] shadow-[0_2px_12px_rgba(109,49,79,0.03)] overflow-hidden flex flex-col">
          <!-- Header Tabel -->
          <div class="p-5 border-b border-[#F4E2EB] flex items-center justify-between">
            <h2 class="text-[16px] font-extrabold text-[#1F1A1D] m-0">Daftar Jadwal &amp; Alokasi Kuota</h2>
          </div>

          <!-- Tabel Responsif -->
          <div class="w-full overflow-x-auto">
            <table class="w-full text-left border-collapse min-w-[900px]">
              <thead class="bg-[#FFF7FA] border-b border-[#F4E2EB]">
                <tr class="text-[#7E7379] text-[11px] font-bold uppercase tracking-wider">
                  <th class="py-3.5 px-4">Dokter &amp; Spesialisasi</th>
                  <th class="py-3.5 px-4">Hari Praktik Aktif</th>
                  <th class="py-3.5 px-4">Jam Operasional</th>
                  <th class="py-3.5 px-4">Kuota &amp; Utilisasi</th>
                  <th class="py-3.5 px-4">Status Kehadiran</th>
                  <th class="py-3.5 px-4 text-center">Aksi</th>
                </tr>
              </thead>
              <tbody class="divide-y divide-[#F8E9F0] text-[13px]">
                <tr
                  v-for="row in paginatedList"
                  :key="row.id"
                  class="hover:bg-[#FFF9FB] transition-colors"
                >
                  <!-- 1. Dokter & Spesialisasi -->
                  <td class="py-4 px-4">
                    <div class="flex items-center gap-3">
                      <!-- Inisial Avatar Bulat -->
                      <div class="w-9 h-9 rounded-full bg-[#FFF0F5] border border-[#F2CEDD] text-[#6D314F] font-black text-[12px] flex items-center justify-center shrink-0">
                        {{ row.initial }}
                      </div>
                      <div class="flex flex-col">
                        <span class="font-extrabold text-[13.5px] text-[#1F1A1D]">
                          {{ row.nama }}
                        </span>
                        <span class="text-[11.5px] text-[#7E7379]">
                          {{ row.spesialis }}
                        </span>
                        <span class="text-[10.5px] text-[#A89CA2] font-mono mt-0.5">
                          {{ row.sip }}
                        </span>
                      </div>
                    </div>
                  </td>

                  <!-- 2. Hari Praktik Aktif -->
                  <td class="py-4 px-4 whitespace-nowrap">
                    <div class="flex items-center gap-1.5 flex-wrap">
                      <span
                        v-for="(h, i) in row.hari"
                        :key="i"
                        :class="[
                          'px-2.5 py-1 rounded-[8px] text-[11px] font-semibold border',
                          row.status === 'Cuti Resmi'
                            ? 'bg-gray-100 border-gray-200 text-gray-400 line-through'
                            : 'bg-[#FFF0F5] border-[#FCE4EC] text-[#6D314F]'
                        ]"
                      >
                        {{ h }}
                      </span>
                    </div>
                  </td>

                  <!-- 3. Jam Operasional -->
                  <td class="py-4 px-4 whitespace-nowrap">
                    <div class="flex flex-col">
                      <div class="flex items-center gap-1.5 font-bold text-[12.5px] text-[#1F1A1D]">
                        <svg class="w-3.5 h-3.5 text-[#6D314F]" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                          <circle cx="12" cy="12" r="10" />
                          <polyline points="12 6 12 12 16 14" />
                        </svg>
                        <span>{{ row.jam }}</span>
                      </div>
                      <span
                        :class="[
                          'text-[11px] mt-0.5',
                          row.status === 'Cuti Resmi' ? 'text-[#BE123C] font-semibold' : 'text-[#7E7379]'
                        ]"
                      >
                        {{ row.durasi }}
                      </span>
                    </div>
                  </td>

                  <!-- 4. Kuota & Utilisasi -->
                  <td class="py-4 px-4 min-w-[170px]">
                    <div v-if="row.status !== 'Cuti Resmi'" class="flex flex-col gap-1.5">
                      <div class="flex items-center justify-between text-[11.5px]">
                        <span class="font-bold text-[#1F1A1D]">
                          {{ row.kuotaTerpakai }} / {{ row.kuotaMaksimal }} Pasien
                        </span>
                        <!-- Label PENUH atau Sisa Slot -->
                        <span
                          v-if="row.kuotaTerpakai >= row.kuotaMaksimal"
                          class="bg-[#E11D48] text-white text-[9.5px] font-extrabold px-1.5 py-0.5 rounded-[4px]"
                        >
                          PENUH
                        </span>
                        <span v-else class="text-[#7E7379] font-medium">
                          Sisa {{ row.sisaKuota }} Slot
                        </span>
                      </div>

                      <!-- Progress Kuota -->
                      <div class="w-full h-1.5 bg-[#FDEBF3] rounded-full overflow-hidden">
                        <div
                          class="h-full rounded-full transition-all"
                          :class="row.kuotaTerpakai >= row.kuotaMaksimal ? 'bg-[#E11D48]' : 'bg-[#6D314F]'"
                          :style="{ width: `${Math.min(100, (row.kuotaTerpakai / row.kuotaMaksimal) * 100)}%` }"
                        ></div>
                      </div>
                    </div>

                    <!-- Jika Cuti Resmi -->
                    <div v-else class="flex flex-col">
                      <span class="text-[11px] font-bold text-[#7E7379]">
                        0 / {{ row.kuotaMaksimal }} Pasien Nonaktif Sementara
                      </span>
                      <span class="text-[10px] text-[#BE123C] mt-0.5">
                        {{ row.keteranganStatus || 'Pendaftaran ditutup otomatis' }}
                      </span>
                    </div>
                  </td>

                  <!-- 5. Status Kehadiran -->
                  <td class="py-4 px-4 whitespace-nowrap">
                    <!-- Status Aktif -->
                    <span
                      v-if="row.status === 'Aktif'"
                      class="inline-flex items-center gap-1.5 text-[11.5px] font-bold text-[#1F1A1D]"
                    >
                      <span class="w-2 h-2 rounded-full bg-[#6D314F]"></span>
                      <span>Aktif</span>
                    </span>

                    <!-- Status Cuti Resmi / Tutup -->
                    <span
                      v-else
                      class="inline-flex items-center gap-1.5 text-[11px] font-bold text-[#BE123C] bg-[#FFF0F5] border border-[#FBCFE8] px-2.5 py-1 rounded-full"
                    >
                      <span class="w-1.5 h-1.5 rounded-full bg-[#BE123C]"></span>
                      <span>{{ row.status }}</span>
                    </span>
                  </td>

                  <!-- 6. Aksi Tindakan -->
                  <td class="py-4 px-4 text-center whitespace-nowrap">
                    <div class="flex items-center justify-center gap-2">
                      <!-- Tombol Atur Kuota / Ubah Cuti -->
                      <button
                        type="button"
                        @click="openQuotaModal(row)"
                        class="bg-white hover:bg-[#FFF0F5] text-[#6D314F] border border-[#F2CEDD] font-bold text-[11.5px] px-3 py-1.5 rounded-[8px] inline-flex items-center gap-1 transition-all cursor-pointer shadow-2xs"
                      >
                        <svg class="w-3.5 h-3.5 text-[#6D314F]" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                          <path d="M12 20h9" />
                          <path d="M16.5 3.5a2.121 2.121 0 0 1 3 3L7 19l-4 1 1-4L16.5 3.5z" />
                        </svg>
                        <span>{{ row.status === 'Cuti Resmi' ? 'Ubah Cuti' : 'Atur Kuota' }}</span>
                      </button>

                      <!-- Tombol Hapus Jadwal (Tempat Sampah Merah) -->
                      <button
                        type="button"
                        @click="openDeleteConfirmModal(row)"
                        title="Hapus Jadwal Dokter"
                        class="w-7 h-7 rounded-[8px] bg-[#FFF0F5] hover:bg-[#FCE4EC] text-[#BE123C] border border-[#FBCFE8] flex items-center justify-center cursor-pointer transition-colors"
                      >
                        <svg class="w-3.5 h-3.5 text-[#BE123C]" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                          <polyline points="3 6 5 6 21 6" />
                          <path d="M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6m3 0V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2" />
                        </svg>
                      </button>
                    </div>
                  </td>
                </tr>

                <!-- Baris Kosong jika tidak ada hasil -->
                <tr v-if="filteredList.length === 0">
                  <td colspan="6" class="text-center py-8 text-[#7E7379] text-[13px]">
                    Tidak ada jadwal dokter yang sesuai dengan pencarian atau filter.
                  </td>
                </tr>
              </tbody>
            </table>
          </div>

          <!-- Pagination Tabel -->
          <div class="p-4 border-t border-[#F4E2EB] flex flex-col sm:flex-row items-center justify-between gap-3 text-[12px] text-[#7E7379]">
            <span>
              Menampilkan {{ filteredList.length > 0 ? (currentPage - 1) * itemsPerPage + 1 : 0 }} – {{ Math.min(currentPage * itemsPerPage, filteredList.length) }} dari {{ filteredList.length }} jadwal dokter aktif
            </span>

            <!-- Tombol Navigasi Halaman -->
            <div class="flex items-center gap-1.5">
              <button
                type="button"
                @click="currentPage = Math.max(1, currentPage - 1)"
                :disabled="currentPage === 1"
                class="w-7 h-7 rounded-[8px] border border-[#F2CEDD] bg-white flex items-center justify-center text-[#55464D] disabled:opacity-40 disabled:cursor-not-allowed hover:bg-[#FFF7FA] cursor-pointer"
              >
                &lt;
              </button>

              <button
                v-for="page in totalPages"
                :key="page"
                type="button"
                @click="currentPage = page"
                :class="[
                  'w-7 h-7 rounded-[8px] font-bold text-[12px] flex items-center justify-center transition-colors cursor-pointer border',
                  currentPage === page
                    ? 'bg-[#6D314F] text-white border-[#6D314F]'
                    : 'bg-white border-[#F2CEDD] text-[#55464D] hover:bg-[#FFF7FA]'
                ]"
              >
                {{ page }}
              </button>

              <button
                type="button"
                @click="currentPage = Math.min(totalPages, currentPage + 1)"
                :disabled="currentPage === totalPages"
                class="w-7 h-7 rounded-[8px] border border-[#F2CEDD] bg-white flex items-center justify-center text-[#55464D] disabled:opacity-40 disabled:cursor-not-allowed hover:bg-[#FFF7FA] cursor-pointer"
              >
                &gt;
              </button>
            </div>
          </div>
        </section>
      </main>
    </div>

    <!-- ============================================== -->
    <!-- MODAL 1: ATUR KUOTA & STATUS DOKTER            -->
    <!-- ============================================== -->
    <div
      v-if="showQuotaModal && selectedDoctor"
      class="fixed inset-0 bg-black/40 backdrop-blur-xs z-50 flex items-center justify-center p-4"
    >
      <div class="bg-white rounded-[20px] max-w-md w-full p-6 border border-[#F2CEDD] shadow-xl flex flex-col gap-4">
        <div class="flex items-center justify-between pb-3 border-b border-[#F8E9F0]">
          <div>
            <h3 class="text-[17px] font-bold text-[#1F1A1D] m-0">Atur Kuota &amp; Status Dokter</h3>
            <span class="text-[12px] text-[#7E7379]">{{ selectedDoctor.nama }}</span>
          </div>
          <button
            type="button"
            @click="showQuotaModal = false"
            class="w-7 h-7 rounded-full bg-gray-100 hover:bg-gray-200 text-gray-600 flex items-center justify-center cursor-pointer border-0"
          >
            ✕
          </button>
        </div>

        <div class="flex flex-col gap-3.5 text-[13px]">
          <div>
            <label class="font-bold text-[#1F1A1D] block mb-1">Status Praktik</label>
            <div class="flex items-center gap-3">
              <label class="flex items-center gap-2 cursor-pointer">
                <input type="radio" value="Aktif" v-model="tempStatus" class="accent-[#6D314F]" />
                <span>Aktif Praktik</span>
              </label>
              <label class="flex items-center gap-2 cursor-pointer">
                <input type="radio" value="Cuti Resmi" v-model="tempStatus" class="accent-[#6D314F]" />
                <span>Cuti Resmi</span>
              </label>
            </div>
          </div>

          <div v-if="tempStatus === 'Cuti Resmi'">
            <label class="font-bold text-[#1F1A1D] block mb-1">Keterangan Cuti</label>
            <input
              type="text"
              v-model="tempCutiNote"
              placeholder="Contoh: Konferensi PERDAMI / Izin Sakit"
              class="w-full bg-[#FFF7FA] border border-[#F2CEDD] rounded-[10px] px-3 py-2 text-[13px] outline-none"
            />
          </div>

          <div>
            <label class="font-bold text-[#1F1A1D] block mb-1">Batas Maksimal Kuota Pasien Harian</label>
            <input
              type="number"
              v-model="tempQuota"
              min="1"
              max="100"
              class="w-full bg-[#FFF7FA] border border-[#F2CEDD] rounded-[10px] px-3 py-2 text-[13px] outline-none"
            />
            <span class="text-[11px] text-[#7E7379] mt-1 block">
              Saat kuota terisi {{ tempQuota }}, sistem booking online otomatis ditutup.
            </span>
          </div>
        </div>

        <div class="flex items-center justify-end gap-2 pt-2 border-t border-[#F8E9F0]">
          <button
            type="button"
            @click="showQuotaModal = false"
            class="px-4 py-2 rounded-[10px] text-[12.5px] font-semibold text-[#55464D] hover:bg-gray-100 border-0 cursor-pointer"
          >
            Batal
          </button>
          <button
            type="button"
            @click="saveQuotaModal"
            :disabled="isSavingQuota"
            class="px-4 py-2 rounded-[10px] text-[12.5px] font-bold bg-[#6D314F] text-white hover:bg-[#55233C] border-0 cursor-pointer shadow-xs disabled:opacity-70 disabled:cursor-not-allowed"
          >
            {{ isSavingQuota ? 'Menyimpan...' : 'Simpan Perubahan' }}
          </button>
        </div>
      </div>
    </div>

    <!-- ============================================== -->
    <!-- MODAL 2: TAMBAH JADWAL DOKTER BARU             -->
    <!-- ============================================== -->
    <div
      v-if="showAddModal"
      class="fixed inset-0 bg-black/40 backdrop-blur-xs z-50 flex items-center justify-center p-4"
    >
      <div class="bg-white rounded-[20px] max-w-lg w-full p-6 border border-[#F2CEDD] shadow-xl flex flex-col gap-4 max-h-[90vh] overflow-y-auto">
        <div class="flex items-center justify-between pb-3 border-b border-[#F8E9F0]">
          <div>
            <h3 class="text-[17px] font-bold text-[#1F1A1D] m-0">Tambah Jadwal Praktik Baru</h3>
            <span class="text-[12px] text-[#7E7379]">Alokasi poliklinik dan kuota antrean dokter</span>
          </div>
          <button
            type="button"
            @click="showAddModal = false"
            class="w-7 h-7 rounded-full bg-gray-100 hover:bg-gray-200 text-gray-600 flex items-center justify-center cursor-pointer border-0"
          >
            ✕
          </button>
        </div>

        <form @submit.prevent="submitNewSchedule" class="flex flex-col gap-3.5 text-[13px]">
          <div>
            <label class="font-bold text-[#1F1A1D] block mb-1">Nama Lengkap &amp; Gelar Dokter *</label>
            <input
              type="text"
              list="dokter-master-options"
              v-model="newSchedule.nama"
              @input="handleNewDoctorNameInput"
              placeholder="Pilih dokter terdaftar atau ketik nama dokter baru"
              required
              class="w-full bg-[#FFF7FA] border border-[#F2CEDD] rounded-[10px] px-3.5 py-2 text-[13px] outline-none"
            />
            <datalist id="dokter-master-options">
              <option v-for="d in doctorMasterList" :key="d.id" :value="d.nama">{{ d.poliNama }}</option>
            </datalist>
            <span v-if="newSchedule.nama.trim() && !matchedExistingDoctor" class="text-[11px] text-[#6D314F] font-semibold mt-1 block">
              Dokter baru akan didaftarkan otomatis via POST /api/admin/dokter sebelum menyimpan jadwal.
            </span>
          </div>

          <div class="grid grid-cols-2 gap-3">
            <div>
              <label class="font-bold text-[#1F1A1D] block mb-1">Poliklinik Tujuan *</label>
              <div class="relative flex items-center">
                <select
                  v-model="newSchedule.spesialis"
                  class="w-full appearance-none bg-[#FFF7FA] border border-[#F2CEDD] rounded-[10px] pl-3 pr-9 py-2 text-[13px] outline-none cursor-pointer"
                >
                  <option v-for="p in poliList" :key="p.id" :value="p.nama">{{ p.nama }}</option>
                </select>
                <div class="pointer-events-none absolute right-3 top-1/2 -translate-y-1/2 flex items-center text-[#6D314F]">
                  <svg class="w-4 h-4" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <polyline points="6 9 12 15 18 9" />
                  </svg>
                </div>
              </div>
            </div>
            <div>
              <label class="font-bold text-[#1F1A1D] block mb-1">
                Nomor SIP Dokter <span v-if="!matchedExistingDoctor" class="text-[#BE123C]">*</span>
              </label>
              <input
                type="text"
                v-model="newSchedule.sip"
                :required="!matchedExistingDoctor"
                placeholder="SIP: 446/SIP.D/2024/..."
                class="w-full bg-[#FFF7FA] border border-[#F2CEDD] rounded-[10px] px-3.5 py-2 text-[13px] outline-none"
              />
            </div>
          </div>

          <div v-if="!matchedExistingDoctor" class="grid grid-cols-2 gap-3">
            <div>
              <label class="font-bold text-[#1F1A1D] block mb-1">NIP Dokter (Opsional)</label>
              <input
                type="text"
                v-model="newSchedule.nip"
                maxlength="30"
                placeholder="Contoh: 198805122026011002"
                class="w-full bg-[#FFF7FA] border border-[#F2CEDD] rounded-[10px] px-3.5 py-2 text-[13px] outline-none"
              />
            </div>
            <div>
              <label class="font-bold text-[#1F1A1D] block mb-1">Email Dokter (Opsional)</label>
              <input
                type="email"
                v-model="newSchedule.email"
                placeholder="dokter@kliniku.id"
                class="w-full bg-[#FFF7FA] border border-[#F2CEDD] rounded-[10px] px-3.5 py-2 text-[13px] outline-none"
              />
            </div>
          </div>

          <div class="grid grid-cols-3 gap-3">
            <div>
              <label class="font-bold text-[#1F1A1D] block mb-1">Jam Mulai</label>
              <input
                type="time"
                v-model="newSchedule.jamMulai"
                class="w-full bg-[#FFF7FA] border border-[#F2CEDD] rounded-[10px] px-3 py-2 text-[13px] outline-none"
              />
            </div>
            <div>
              <label class="font-bold text-[#1F1A1D] block mb-1">Jam Selesai</label>
              <input
                type="time"
                v-model="newSchedule.jamSelesai"
                class="w-full bg-[#FFF7FA] border border-[#F2CEDD] rounded-[10px] px-3 py-2 text-[13px] outline-none"
              />
            </div>
            <div>
              <label class="font-bold text-[#1F1A1D] block mb-1">Hari Praktik (1–7) *</label>
              <div class="relative flex items-center">
                <select
                  v-model.number="newSchedule.hariAngka"
                  required
                  class="w-full appearance-none bg-[#FFF7FA] border border-[#F2CEDD] rounded-[10px] pl-3 pr-8 py-2 text-[13px] outline-none cursor-pointer"
                >
                  <option v-for="h in hariOptions" :key="h.value" :value="h.value">
                    {{ h.value }} - {{ h.label }}
                  </option>
                </select>
                <div class="pointer-events-none absolute right-2.5 top-1/2 -translate-y-1/2 flex items-center text-[#6D314F]">
                  <svg class="w-3.5 h-3.5" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <polyline points="6 9 12 15 18 9" />
                  </svg>
                </div>
              </div>
            </div>
          </div>

          <div>
            <label class="font-bold text-[#1F1A1D] block mb-1">Alokasi Maksimal Kuota Pasien</label>
            <input
              type="number"
              v-model="newSchedule.kuotaMaksimal"
              min="5"
              max="100"
              required
              class="w-full bg-[#FFF7FA] border border-[#F2CEDD] rounded-[10px] px-3.5 py-2 text-[13px] outline-none"
            />
          </div>

          <div class="flex items-center justify-end gap-2 pt-3 border-t border-[#F8E9F0]">
            <button
              type="button"
              @click="showAddModal = false"
              class="px-4 py-2 rounded-[10px] text-[12.5px] font-semibold text-[#55464D] hover:bg-gray-100 border-0 cursor-pointer"
            >
              Batal
            </button>
            <button
              type="submit"
              :disabled="isSubmittingNew"
              class="px-5 py-2 rounded-[10px] text-[12.5px] font-bold bg-[#6D314F] text-white hover:bg-[#55233C] border-0 cursor-pointer shadow-xs disabled:opacity-70 disabled:cursor-not-allowed"
            >
              {{ isSubmittingNew ? 'Menyimpan...' : 'Simpan Jadwal Baru' }}
            </button>
          </div>
        </form>
      </div>
    </div>

    <!-- POP UP KONFIRMASI HAPUS JADWAL DOKTER (PILIHAN YAKIN ATAU TIDAK) -->
    <Teleport to="body">
      <Transition
        enter-active-class="transition-all duration-200 ease-out"
        enter-from-class="opacity-0 scale-95"
        enter-to-class="opacity-100 scale-100"
        leave-active-class="transition-all duration-150 ease-in"
        leave-from-class="opacity-100 scale-100"
        leave-to-class="opacity-0 scale-95"
      >
        <div
          v-if="showDeleteConfirmModal && scheduleToDelete"
          class="fixed inset-0 z-[9999] bg-black/50 backdrop-blur-[2px] flex items-center justify-center p-4"
          @click.self="cancelDeleteSchedule"
        >
          <div class="w-full max-w-[420px] bg-white rounded-[22px] border border-[#F2CEDD] p-6 shadow-[0_20px_50px_rgba(109,49,79,0.2)] text-center flex flex-col items-center box-border">
            <!-- Icon Sampah Peringatan Merah -->
            <div class="w-14 h-14 rounded-full bg-rose-50 text-[#BE123C] border-2 border-rose-100 flex items-center justify-center mb-4 shadow-xs">
              <svg class="w-7 h-7" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">
                <polyline points="3 6 5 6 21 6" />
                <path d="M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6m3 0V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2" />
                <line x1="10" y1="11" x2="10" y2="17" />
                <line x1="14" y1="11" x2="14" y2="17" />
              </svg>
            </div>

            <h3 class="text-[18px] font-extrabold text-[#1F1A1D] m-0">Hapus Jadwal Dokter?</h3>
            <p class="text-[13px] text-[#55464D] mt-2 mb-4 leading-relaxed">
              Apakah Anda yakin ingin menghapus jadwal dan alokasi kuota dokter ini dari data? Tindakan ini tidak dapat dibatalkan.
            </p>

            <!-- Info Jadwal Dokter yang Akan Dihapus -->
            <div class="w-full bg-[#FFF7FA] border border-[#F2CEDD] rounded-[14px] p-3.5 mb-5 text-left flex items-center justify-between">
              <div class="min-w-0 pr-2">
                <span class="text-[10px] font-bold uppercase tracking-wider text-[#7E7379] block">Dokter &amp; Poliklinik</span>
                <span class="text-[14px] font-black text-[#6D314F] block mt-0.5 truncate">
                  {{ scheduleToDelete.nama }}
                </span>
                <span class="text-[11.5px] text-[#55464D] block mt-0.5">
                  {{ scheduleToDelete.spesialis }} &bull; {{ scheduleToDelete.jam }}
                </span>
              </div>
              <span class="px-2.5 py-1 rounded-full text-[10.5px] font-black bg-rose-100 text-[#BE123C] shrink-0">
                Hapus
              </span>
            </div>

            <!-- Tombol Pilihan: Yakin / Tidak -->
            <div class="flex items-center gap-3 w-full">
              <button
                type="button"
                @click="cancelDeleteSchedule"
                class="flex-1 py-2.5 px-4 rounded-[12px] border border-[#E5BED1] bg-white text-[#55464D] font-bold text-[13px] hover:bg-[#FFF7FA] cursor-pointer transition-colors"
              >
                Tidak, Batalkan
              </button>
              <button
                type="button"
                @click="confirmDeleteSchedule"
                class="flex-1 py-2.5 px-4 rounded-[12px] border border-transparent bg-[#BE123C] text-white font-bold text-[13px] hover:bg-[#9F1239] cursor-pointer transition-colors shadow-sm"
              >
                Ya, Yakin Hapus
              </button>
            </div>
          </div>
        </div>
      </Transition>
    </Teleport>

    <!-- TOAST NOTIFIKASI REAL-TIME ADMIN -->
    <Teleport to="body">
      <Transition
        enter-active-class="transition duration-300 ease-out"
        enter-from-class="transform translate-y-[-16px] opacity-0"
        enter-to-class="transform translate-y-0 opacity-100"
        leave-active-class="transition duration-200 ease-in"
        leave-from-class="transform translate-y-0 opacity-100"
        leave-to-class="transform translate-y-[-16px] opacity-0"
      >
        <div
          v-if="showToast"
          class="fixed top-5 left-1/2 -translate-x-1/2 z-[10000] w-auto max-w-[92vw] sm:max-w-[480px] pointer-events-auto"
        >
          <div
            :class="[
              'rounded-[20px] px-4 py-3 flex items-center gap-3 shadow-[0_8px_30px_rgba(16,185,129,0.18)] border',
              toastType === 'warning'
                ? 'bg-[#FFFBEB] border-[#FDE68A]'
                : 'bg-[#EAFBF3] border-[#A7F3D0]'
            ]"
          >
            <!-- Checkmark Icon -->
            <div
              :class="[
                'w-7 h-7 rounded-full flex items-center justify-center shrink-0',
                toastType === 'warning'
                  ? 'bg-[#F59E0B] text-white'
                  : 'bg-[#10B981] text-white'
              ]"
            >
              <svg v-if="toastType !== 'warning'" class="w-4 h-4" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round">
                <polyline points="20 6 9 17 4 12" />
              </svg>
              <svg v-else class="w-4 h-4" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round">
                <line x1="12" y1="8" x2="12" y2="12" />
                <line x1="12" y1="16" x2="12.01" y2="16" />
              </svg>
            </div>

            <div class="flex flex-col min-w-0 pr-1">
              <div class="flex items-center gap-2 flex-wrap">
                <span
                  :class="[
                    'text-[10px] font-bold px-2 py-0.5 rounded-full uppercase tracking-wider',
                    toastType === 'warning'
                      ? 'bg-amber-100 text-amber-800'
                      : 'bg-emerald-100 text-emerald-800'
                  ]"
                >
                  {{ toastTag }}
                </span>
                <span class="text-[13px] font-bold text-[#1F1A1D]">{{ toastTitle }}</span>
              </div>
              <span class="text-[11.5px] text-[#55464D] mt-0.5 leading-snug">{{ toastMessage }}</span>
            </div>

            <!-- Close Button -->
            <button
              type="button"
              @click="showToast = false"
              class="ml-auto text-[#7E7379] hover:text-[#1F1A1D] p-1 border-0 bg-transparent cursor-pointer rounded-full"
            >
              <svg class="w-4 h-4" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                <line x1="18" y1="6" x2="6" y2="18" />
                <line x1="6" y1="6" x2="18" y2="18" />
              </svg>
            </button>
          </div>
        </div>
      </Transition>
    </Teleport>

    <!-- Pop Up Konfirmasi Keluar dari Portal Admin (Yakin atau Tidak) -->
    <AdminLogoutModal
      :isOpen="showLogoutModal"
      :adminName="adminUser.nama"
      @close="showLogoutModal = false"
      @confirm="confirmLogout"
    />
  </div>
</template>
