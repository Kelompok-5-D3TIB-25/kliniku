<script setup>
import { ref, computed, onMounted } from 'vue'
import { useRouter, RouterLink } from 'vue-router'
import api, { adminApi } from '@/services/api'
import { downloadVisitReportPdf, downloadVisitReportExcel } from '@/utils/reportExport'
import AdminLogoutModal from '@/components/AdminLogoutModal.vue'
import logoKliniku from '@/assets/logo-kliniku.png'

const router = useRouter()
const showLogoutModal = ref(false)
const logoLoadError = ref(false)

// Helper tanggal hari ini YYYY-MM-DD (waktu lokal)
const getTodayDateStr = () => {
  const d = new Date()
  const y = d.getFullYear()
  const m = String(d.getMonth() + 1).padStart(2, '0')
  const day = String(d.getDate()).padStart(2, '0')
  return `${y}-${m}-${day}`
}

const formatTodayIndo = () => {
  return new Date().toLocaleDateString('id-ID', {
    weekday: 'long',
    day: 'numeric',
    month: 'long',
    year: 'numeric',
  })
}

// Data Admin Aktif
const adminUser = ref({
  nama: 'Admin Loket',
  role: 'Loket Pelayanan & Kasir',
  statusLoket: 'Online',
  tanggalHariIni: formatTodayIndo()
})

// Filter Form State
const filterTanggal = ref(getTodayDateStr())
const filterPoli = ref('Semua')
const filterStatus = ref('Semua')
const searchQuery = ref('')
const currentPage = ref(1)
const itemsPerPage = 10

// Master Data dari API
const poliList = ref([])
const allVisits = ref([])
const isLoadingReport = ref(false)
const isExportingPdf = ref(false)
const isExportingExcel = ref(false)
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

// Mapping status backend ke kategori UI
const mapVisitStatusLabel = (status) => {
  if (status === 'selesai') return 'Selesai'
  if (status === 'batal' || status === 'dilewati') return 'Batal / Dilewati'
  return 'Sedang Menunggu'
}

// Muat profil admin & daftar poli
const fetchMasterOptions = async () => {
  try {
    const [meRes, poliRes] = await Promise.all([
      api.get('/me').catch(() => null),
      api.get('/polis').catch(() => null),
    ])

    const me = meRes?.data?.data
    if (me) {
      adminUser.value = {
        ...adminUser.value,
        nama: me.user_nama || 'Admin Loket',
        role: me.profile?.jabatan || 'Loket Pelayanan & Kasir',
      }
    }

    const rawPolis = Array.isArray(poliRes?.data?.data) ? poliRes.data.data : []
    poliList.value = rawPolis.map((p) => ({
      id: p.poli_id,
      nama: p.poli_nama,
    }))
  } catch (e) {
    // ignore
  }
}

// Helper hitung usia dari tanggal lahir YYYY-MM-DD
const calculateAgeFromBirthDate = (tglLahir) => {
  if (!tglLahir) return '-'
  const birth = new Date(String(tglLahir).slice(0, 10))
  if (Number.isNaN(birth.getTime())) return '-'
  const today = new Date()
  let age = today.getFullYear() - birth.getFullYear()
  const monthDiff = today.getMonth() - birth.getMonth()
  if (monthDiff < 0 || (monthDiff === 0 && today.getDate() < birth.getDate())) {
    age--
  }
  return age >= 0 ? `${age} Thn` : '-'
}

// Bangun parameter filter query backend untuk laporan kunjungan & export CSV
const buildReportFilterParams = () => {
  const params = {}
  if (filterTanggal.value) {
    params.tanggal_mulai = filterTanggal.value
    params.tanggal_selesai = filterTanggal.value
  }
  if (filterPoli.value !== 'Semua') {
    params.poli_id = filterPoli.value
  }
  if (filterStatus.value === 'Selesai') {
    params.status = 'selesai'
  } else if (filterStatus.value === 'Sedang Menunggu') {
    params.status_grup = 'menunggu'
  } else if (filterStatus.value === 'Batal / Dilewati') {
    params.status_grup = 'batal_dilewati'
  }
  return params
}

// Muat rekap laporan kunjungan dari GET /admin/laporan-kunjungan
const fetchReport = async (showSuccessToast = false) => {
  isLoadingReport.value = true
  try {
    const params = buildReportFilterParams()

    const res = await adminApi.getVisitReport(params)
    const rows = Array.isArray(res.data?.data?.daftar_kunjungan)
      ? res.data.data.daftar_kunjungan
      : []

    allVisits.value = rows.map((r, idx) => {
      const waktuRaw = r.waktu_checkin || r.waktu_panggil || r.waktu_selesai || ''
      const tglLahir = r.tgl_lahir || r.tanggal_lahir || ''
      let usiaLabel = '-'
      if (r.usia !== undefined && r.usia !== null && r.usia !== '') {
        usiaLabel = typeof r.usia === 'number' || /^\d+$/.test(String(r.usia))
          ? `${r.usia} Thn`
          : String(r.usia)
      } else if (tglLahir) {
        usiaLabel = calculateAgeFromBirthDate(tglLahir)
      }

      return {
        id: r.antrean_id,
        no: idx + 1,
        tanggal: r.tanggal || '-',
        waktu: waktuRaw ? String(waktuRaw).slice(0, 5) : (r.tanggal || '-'),
        noAntrean: r.nomor_antrean || '-',
        nama: r.nama_pasien || 'Pasien Walk-in',
        nik: r.user_nik || r.nik || r.norm || '-',
        norm: r.norm || '-',
        tanggalLahir: tglLahir,
        usia: usiaLabel,
        jenisKelamin: r.jenis_kelamin || '-',
        poli: r.poli || '-',
        dokter: r.dokter || '-',
        pendaftaran: r.jenis === 'walkin' ? 'Walk-in Loket' : 'Online Booking',
        rawStatus: r.status,
        status: mapVisitStatusLabel(r.status),
      }
    })

    if (showSuccessToast) {
      triggerToast(
        'Laporan Diperbarui!',
        `Menampilkan ${allVisits.value.length} data kunjungan untuk filter yang dipilih.`,
        'Laporan Kunjungan'
      )
    }
  } catch (err) {
    allVisits.value = []
    triggerToast(
      'Gagal Memuat Laporan',
      extractApiError(err, 'Tidak dapat mengambil data rekap laporan kunjungan dari server.'),
      'Error',
      'warning'
    )
  } finally {
    isLoadingReport.value = false
  }
}

onMounted(async () => {
  await fetchMasterOptions()
  await fetchReport(false)
})

// Filtered List (pencarian lokal & status terkelompok)
const filteredVisits = computed(() => {
  return allVisits.value.filter(item => {
    const q = searchQuery.value.toLowerCase()
    const matchSearch =
      item.nama.toLowerCase().includes(q) ||
      item.nik.toLowerCase().includes(q) ||
      item.norm.toLowerCase().includes(q) ||
      item.noAntrean.toLowerCase().includes(q) ||
      item.poli.toLowerCase().includes(q)

    const matchStatus = filterStatus.value === 'Semua' || item.status === filterStatus.value

    return matchSearch && matchStatus
  })
})

// Metrics
const totalKunjungan = computed(() => filteredVisits.value.length)
const totalSelesai = computed(() => filteredVisits.value.filter(v => v.status === 'Selesai').length)
const totalBatal = computed(() => filteredVisits.value.filter(v => v.status === 'Batal / Dilewati').length)

// Pagination
const totalPages = computed(() => Math.ceil(filteredVisits.value.length / itemsPerPage) || 1)
const paginatedVisits = computed(() => {
  const start = (currentPage.value - 1) * itemsPerPage
  return filteredVisits.value.slice(start, start + itemsPerPage)
})

// Aksi Tampilkan Filter
const applyFilter = async () => {
  currentPage.value = 1
  await fetchReport(true)
}

// Reset Filter
const resetFilter = async () => {
  filterTanggal.value = getTodayDateStr()
  filterPoli.value = 'Semua'
  filterStatus.value = 'Semua'
  searchQuery.value = ''
  currentPage.value = 1
  await fetchReport(false)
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

const formatTanggalFilterIndo = (dateStr) => {
  if (!dateStr) return 'Semua Tanggal'
  const parsed = new Date(`${String(dateStr).slice(0, 10)}T00:00:00`)
  if (Number.isNaN(parsed.getTime())) return String(dateStr)
  return parsed.toLocaleDateString('id-ID', {
    day: 'numeric',
    month: 'long',
    year: 'numeric',
  })
}

const buildExportPayload = () => {
  const selectedPoli =
    filterPoli.value === 'Semua'
      ? 'Semua Poli (Semua Departemen)'
      : poliList.value.find((p) => String(p.id) === String(filterPoli.value))?.nama || String(filterPoli.value)

  const exportedAt =
    new Date().toLocaleString('id-ID', {
      day: '2-digit',
      month: 'short',
      year: 'numeric',
      hour: '2-digit',
      minute: '2-digit',
    }) + ' WIB'

  return {
    visits: filteredVisits.value,
    filters: {
      rawTanggal: filterTanggal.value || getTodayDateStr(),
      tanggalLabel: formatTanggalFilterIndo(filterTanggal.value),
      poliLabel: selectedPoli,
      statusLabel: filterStatus.value === 'Semua' ? 'Semua Status Pelayanan' : filterStatus.value,
      searchQuery: searchQuery.value.trim(),
    },
    summary: {
      total: totalKunjungan.value,
      selesai: totalSelesai.value,
      batal: totalBatal.value,
    },
    adminName: adminUser.value.nama || 'Admin Loket',
    exportedAt,
    logoUrl: logoKliniku,
  }
}

// Aksi Unduh PDF Resmi (.pdf terformat formal A4 Landscape)
const unduhPdf = async () => {
  if (isExportingPdf.value) return
  isExportingPdf.value = true

  try {
    const filename = await downloadVisitReportPdf(buildExportPayload())
    triggerToast(
      'Laporan PDF Berhasil Diunduh!',
      `File ${filename} berisi ${filteredVisits.value.length} data terfilter siap dibuka atau dicetak.`,
      'Unduh PDF'
    )
  } catch (err) {
    triggerToast(
      'Gagal Membuat PDF',
      err?.message || 'Tidak dapat membuat file PDF laporan kunjungan.',
      'Error',
      'warning'
    )
  } finally {
    isExportingPdf.value = false
  }
}

// Aksi Unduh Excel (.xlsx) Resmi sesuai filter & pencarian aktif
const unduhExcel = async () => {
  if (isExportingExcel.value) return
  isExportingExcel.value = true

  try {
    const filename = downloadVisitReportExcel(buildExportPayload())
    triggerToast(
      'Laporan Excel (.xlsx) Berhasil Diunduh!',
      `File ${filename} berisi ${filteredVisits.value.length} data kunjungan terfilter.`,
      'Unduh Excel'
    )
  } catch (err) {
    triggerToast(
      'Gagal Mengunduh Excel',
      err?.message || 'Tidak dapat membuat file Excel (.xlsx) laporan kunjungan.',
      'Error',
      'warning'
    )
  } finally {
    isExportingExcel.value = false
  }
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
    <aside class="w-[240px] shrink-0 bg-[#FFF7FA] border-r border-[#F2CEDD] min-h-screen p-5 flex flex-col justify-between box-border print:hidden">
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

        <!-- Status Loket (Aktif) -->
        <div class="flex items-center justify-between px-1 text-[12px] text-[#55464D]">
          <span>Status Loket</span>
          <span class="inline-flex items-center gap-1.5 font-bold text-[#1F1A1D]">
            <span class="w-2 h-2 rounded-full bg-[#6D314F]"></span>
            <span>{{ adminUser.statusLoket }}</span>
          </span>
        </div>

        <!-- Menu Navigasi Utama -->
        <nav class="flex flex-col gap-1.5">
          <!-- Beranda / Dashboard Loket -->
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

          <!-- Jadwal & Kuota Dokter -->
          <RouterLink
            to="/admin/jadwal"
            class="w-full flex items-center gap-3 px-3.5 py-2.5 rounded-[12px] text-[13px] font-semibold text-left transition-all no-underline text-[#55464D] hover:bg-[#FCE4EC] hover:text-[#6D314F]"
          >
            <svg class="w-4 h-4 shrink-0" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <rect x="3" y="4" width="18" height="18" rx="2" ry="2" />
              <line x1="16" y1="2" x2="16" y2="6" />
              <line x1="8" y1="2" x2="8" y2="6" />
              <line x1="3" y1="10" x2="21" y2="10" />
            </svg>
            <span>Jadwal &amp; Kuota Dokter</span>
          </RouterLink>

          <!-- Laporan Kunjungan (Aktif) -->
          <button
            type="button"
            class="w-full flex items-center gap-3 px-3.5 py-2.5 rounded-[12px] text-[13px] font-bold text-left transition-all cursor-default border-0 bg-[#6D314F] text-white shadow-sm"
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
    <!-- 2. KONTEN UTAMA LAPORAN KUNJUNGAN              -->
    <!-- ============================================== -->
    <div class="flex-1 flex flex-col min-w-0">
      <!-- 2.1 Top Bar Header: Tanggal & Profil Admin -->
      <header class="w-full bg-transparent px-6 lg:px-8 py-4 flex items-center justify-between box-border print:hidden">
        <!-- Tanggal Hari Ini -->
        <div class="flex items-center gap-2 text-[12.5px] font-medium text-[#55464D]">
        </div>

        <!-- Profil Admin Pill -->
        <div class="flex items-center gap-2.5 bg-white border border-[#F2CEDD] rounded-full px-3 py-1.5 shadow-2xs shrink-0">
          <div class="w-7 h-7 rounded-full bg-[#6D314F] text-white flex items-center justify-center font-bold text-[11px]">
            <svg class="w-4 h-4 text-white" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
              <path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2" />
              <circle cx="12" cy="7" r="4" />
            </svg>
          </div>
          <span class="text-[13px] font-extrabold text-[#1F1A1D] pr-1">{{ adminUser.nama }}</span>
        </div>
      </header>

      <!-- 2.2 Konten Utama Halaman -->
      <main class="flex-1 px-6 lg:px-8 pb-10 flex flex-col gap-6 box-border">
        <!-- Judul Halaman -->
        <section>
          <div>
            <h1 class="text-[22px] md:text-[24px] font-black text-[#1F1A1D] m-0 tracking-tight">
              Rekap &amp; Unduh Laporan Kunjungan Pasien
            </h1>
          </div>
        </section>

        <!-- Form Filter Kunjungan -->
        <section class="bg-[#FFF7FA] p-4 rounded-[18px] border border-[#F4E2EB] shadow-xs print:hidden">
          <div class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-3 items-end">
            <!-- 1. Periode Tanggal -->
            <div class="flex flex-col gap-1">
              <label class="text-[11.5px] font-bold text-[#55464D]">Periode Tanggal (Harian / Rentang)</label>
              <div class="relative">
                <input
                  type="date"
                  v-model="filterTanggal"
                  class="w-full bg-white border border-[#F2CEDD] rounded-[12px] px-3 py-2 text-[12.5px] text-[#1F1A1D] outline-none shadow-2xs"
                />
              </div>
            </div>

            <!-- 2. Poliklinik Tujuan -->
            <div class="flex flex-col gap-1">
              <label class="text-[11.5px] font-bold text-[#55464D]">Poliklinik Tujuan</label>
              <div class="relative flex items-center">
                <select
                  v-model="filterPoli"
                  class="w-full appearance-none bg-white border border-[#F2CEDD] rounded-[12px] pl-3 pr-9 py-2 text-[12.5px] text-[#1F1A1D] outline-none shadow-2xs cursor-pointer"
                >
                  <option value="Semua">Semua Poli (Semua Departemen)</option>
                  <option v-for="p in poliList" :key="p.id" :value="p.id">{{ p.nama }}</option>
                </select>
                <div class="pointer-events-none absolute right-3 top-1/2 -translate-y-1/2 flex items-center text-[#6D314F]">
                  <svg class="w-4 h-4" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <polyline points="6 9 12 15 18 9" />
                  </svg>
                </div>
              </div>
            </div>

            <!-- 3. Status Kunjungan Pasien -->
            <div class="flex flex-col gap-1">
              <label class="text-[11.5px] font-bold text-[#55464D]">Status Kunjungan Pasien</label>
              <div class="relative flex items-center">
                <select
                  v-model="filterStatus"
                  class="w-full appearance-none bg-white border border-[#F2CEDD] rounded-[12px] pl-3 pr-9 py-2 text-[12.5px] text-[#1F1A1D] outline-none shadow-2xs cursor-pointer"
                >
                  <option value="Semua">Semua Status Pelayanan</option>
                  <option value="Selesai">Selesai</option>
                  <option value="Sedang Menunggu">Sedang Menunggu</option>
                  <option value="Batal / Dilewati">Batal / Dilewati</option>
                </select>
                <div class="pointer-events-none absolute right-3 top-1/2 -translate-y-1/2 flex items-center text-[#6D314F]">
                  <svg class="w-4 h-4" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <polyline points="6 9 12 15 18 9" />
                  </svg>
                </div>
              </div>
            </div>

            <!-- 4. Tombol Tampilkan & Reset -->
            <div class="flex items-center gap-2">
              <button
                type="button"
                @click="applyFilter"
                :disabled="isLoadingReport"
                class="flex-1 bg-[#6D314F] hover:bg-[#55233C] text-white py-2 px-4 rounded-[12px] text-[12.5px] font-bold flex items-center justify-center gap-1.5 transition-colors cursor-pointer border-0 shadow-xs disabled:opacity-70 disabled:cursor-not-allowed"
              >
                <svg class="w-4 h-4 text-white" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2">
                  <path d="M21 21l-6-6m2-5a7 7 0 11-14 0 7 7 0 0114 0z" />
                </svg>
                <span>{{ isLoadingReport ? 'Memuat...' : 'Tampilkan' }}</span>
              </button>

              <button
                type="button"
                @click="resetFilter"
                title="Reset Filter"
                class="w-9 h-9 rounded-[12px] bg-white border border-[#F2CEDD] flex items-center justify-center text-[#7E7379] hover:bg-rose-50 hover:text-[#6D314F] transition-colors cursor-pointer shadow-2xs"
              >
                <svg class="w-4 h-4" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                  <path d="M1 4v6h6M23 20v-6h-6" />
                  <path d="M20.49 9A9 9 0 0 0 5.64 5.64L1 10m22 4l-4.64 4.36A9 9 0 0 1 3.51 15" />
                </svg>
              </button>
            </div>
          </div>
        </section>

        <!-- 3 Kartu Metrik Ringkasan -->
        <section class="grid grid-cols-1 sm:grid-cols-3 gap-4">
          <!-- Card 1: TOTAL KUNJUNGAN -->
          <div class="bg-white rounded-[16px] p-4 border border-[#F4E2EB] shadow-[0_2px_10px_rgba(109,49,79,0.03)] flex items-center justify-between">
            <div class="flex flex-col">
              <span class="text-[11px] font-bold text-[#7E7379] uppercase tracking-wider">TOTAL KUNJUNGAN</span>
              <div class="flex items-baseline gap-1 mt-1">
                <span class="text-[28px] font-black text-[#1F1A1D] leading-none">{{ totalKunjungan }}</span>
                <span class="text-[12.5px] font-semibold text-[#55464D]">Pasien</span>
              </div>
            </div>
            <div class="w-10 h-10 rounded-xl bg-[#FFF0F5] text-[#6D314F] flex items-center justify-center shrink-0">
              <svg class="w-5 h-5" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                <path d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2" />
                <circle cx="9" cy="7" r="4" />
                <path d="M23 21v-2a4 4 0 0 0-3-3.87" />
                <path d="M16 3.13a4 4 0 0 1 0 7.75" />
              </svg>
            </div>
          </div>

          <!-- Card 2: SELESAI DIPERIKSA -->
          <div class="bg-white rounded-[16px] p-4 border border-[#F4E2EB] shadow-[0_2px_10px_rgba(109,49,79,0.03)] flex items-center justify-between">
            <div class="flex flex-col">
              <span class="text-[11px] font-bold text-[#7E7379] uppercase tracking-wider">SELESAI DIPERIKSA</span>
              <div class="flex items-baseline gap-1 mt-1">
                <span class="text-[28px] font-black text-[#1F1A1D] leading-none">{{ totalSelesai }}</span>
                <span class="text-[12.5px] font-semibold text-[#55464D]">Pasien</span>
              </div>
            </div>
            <div class="w-10 h-10 rounded-xl bg-[#ECFDF5] text-[#059669] flex items-center justify-center shrink-0">
              <svg class="w-5 h-5" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5">
                <polyline points="20 6 9 17 4 12" />
              </svg>
            </div>
          </div>

          <!-- Card 3: BATAL / DILEWATI -->
          <div class="bg-white rounded-[16px] p-4 border border-[#F4E2EB] shadow-[0_2px_10px_rgba(109,49,79,0.03)] flex items-center justify-between">
            <div class="flex flex-col">
              <span class="text-[11px] font-bold text-[#7E7379] uppercase tracking-wider">BATAL / DILEWATI</span>
              <div class="flex items-baseline gap-1 mt-1">
                <span class="text-[28px] font-black text-[#1F1A1D] leading-none">{{ totalBatal }}</span>
                <span class="text-[12.5px] font-semibold text-[#55464D]">Pasien</span>
              </div>
            </div>
            <div class="w-10 h-10 rounded-xl bg-[#FFF0F5] text-[#BE123C] flex items-center justify-center shrink-0">
              <svg class="w-5 h-5" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                <line x1="18" y1="6" x2="6" y2="18" />
                <line x1="6" y1="6" x2="18" y2="18" />
              </svg>
            </div>
          </div>
        </section>

        <!-- Tabel Pratinjau Data Kunjungan Pasien -->
        <section class="bg-white rounded-[18px] border border-[#F4E2EB] shadow-[0_2px_12px_rgba(109,49,79,0.03)] overflow-hidden flex flex-col">
          <!-- Baris Kontrol Atas Tabel: Judul, Search, Tombol Cetak/Unduh -->
          <div class="p-5 border-b border-[#F4E2EB] flex flex-col lg:flex-row lg:items-center justify-between gap-4">
            <div class="flex items-center gap-2.5">
              <h2 class="text-[16px] font-extrabold text-[#1F1A1D] m-0">Pratinjau Data Kunjungan Pasien</h2>
              <span class="bg-[#FFF0F5] border border-[#FCE4EC] text-[#6D314F] text-[11px] font-bold px-2.5 py-0.5 rounded-full">
                {{ totalKunjungan }} Data Terfilter
              </span>
            </div>

            <!-- Search Bar Tengah -->
            <div class="relative w-full lg:max-w-xs print:hidden">
              <span class="absolute inset-y-0 left-3 flex items-center pointer-events-none text-[#7E7379]">
                <svg class="w-3.5 h-3.5" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2">
                  <circle cx="11" cy="11" r="8" />
                  <line x1="21" y1="21" x2="16.65" y2="16.65" />
                </svg>
              </span>
              <input
                v-model="searchQuery"
                type="text"
                placeholder="Cari nama pasien, NIK, atau no antrean..."
                class="w-full bg-[#FFF7FA] border border-[#F2CEDD] rounded-[12px] pl-9 pr-3 py-1.5 text-[12px] text-[#1F1A1D] outline-none shadow-2xs focus:border-[#6D314F]"
              />
            </div>

            <!-- Tombol Aksi Ekspor (PDF, Excel) -->
            <div class="flex items-center gap-2 flex-wrap print:hidden">
              <!-- Tombol Unduh PDF (Resmi) -->
              <button
                type="button"
                @click="unduhPdf"
                :disabled="isExportingPdf"
                class="bg-white hover:bg-[#FFF7FA] border border-[#F2CEDD] text-[#55464D] px-3.5 py-1.5 rounded-[10px] text-[12px] font-bold flex items-center gap-1.5 cursor-pointer shadow-2xs transition-colors disabled:opacity-70 disabled:cursor-not-allowed"
              >
                <svg class="w-3.5 h-3.5 text-[#BE123C]" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                  <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z" />
                  <polyline points="14 2 14 8 20 8" />
                  <line x1="16" y1="13" x2="8" y2="13" />
                  <line x1="16" y1="17" x2="8" y2="17" />
                </svg>
                <span>{{ isExportingPdf ? 'Membuat PDF...' : 'Unduh PDF (Resmi)' }}</span>
              </button>

              <!-- Tombol Unduh Excel (.xlsx) -->
              <button
                type="button"
                @click="unduhExcel"
                :disabled="isExportingExcel"
                class="bg-[#6D314F] hover:bg-[#55233C] text-white px-3.5 py-1.5 rounded-[10px] text-[12px] font-bold flex items-center gap-1.5 cursor-pointer shadow-xs border-0 transition-colors disabled:opacity-70 disabled:cursor-not-allowed"
              >
                <svg class="w-3.5 h-3.5 text-white" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                  <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z" />
                  <polyline points="14 2 14 8 20 8" />
                  <line x1="8" y1="13" x2="16" y2="13" />
                  <line x1="8" y1="17" x2="16" y2="17" />
                  <polyline points="10 9 9 9 8 9" />
                </svg>
                <span>{{ isExportingExcel ? 'Membuat Excel...' : 'Unduh Excel (.xlsx)' }}</span>
              </button>
            </div>
          </div>

          <!-- Tabel Data Kunjungan -->
          <div class="w-full overflow-x-auto">
            <table class="w-full text-left border-collapse min-w-[950px]">
              <thead class="bg-[#FFF7FA] border-b border-[#F4E2EB]">
                <tr class="text-[#7E7379] text-[11px] font-bold uppercase tracking-wider">
                  <th class="py-3 px-4 w-12 text-center">No.</th>
                  <th class="py-3 px-4">Waktu</th>
                  <th class="py-3 px-4">No. Antrean</th>
                  <th class="py-3 px-4">Nama Pasien &amp; Identitas</th>
                  <th class="py-3 px-4">Poliklinik &amp; Dokter</th>
                  <th class="py-3 px-4">Pendaftaran</th>
                  <th class="py-3 px-4 text-center">Status Layanan</th>
                </tr>
              </thead>
              <tbody class="divide-y divide-[#F8E9F0] text-[13px]">
                <tr
                  v-for="row in paginatedVisits"
                  :key="row.id"
                  class="hover:bg-[#FFF9FB] transition-colors"
                >
                  <!-- 1. No. -->
                  <td class="py-3.5 px-4 text-center text-[#7E7379] font-medium">
                    {{ row.no }}
                  </td>

                  <!-- 2. Waktu -->
                  <td class="py-3.5 px-4 font-bold text-[#1F1A1D] whitespace-nowrap">
                    {{ row.waktu }}
                  </td>

                  <!-- 3. No. Antrean -->
                  <td class="py-3.5 px-4 whitespace-nowrap">
                    <span class="inline-block bg-[#FDEBF3] text-[#6D314F] font-extrabold text-[12.5px] px-2.5 py-0.5 rounded-[6px]">
                      {{ row.noAntrean }}
                    </span>
                  </td>

                  <!-- 4. Nama Pasien & Identitas -->
                  <td class="py-3.5 px-4">
                    <div class="flex flex-col">
                      <span class="font-extrabold text-[13.5px] text-[#1F1A1D]">
                        {{ row.nama }}
                      </span>
                      <span class="text-[11px] text-[#7E7379] font-mono mt-0.5">
                        NIK: {{ row.nik }} • {{ row.usia }} • {{ row.jenisKelamin }}
                        <template v-if="row.norm && row.norm !== '-' && row.norm !== row.nik">
                          • RM: {{ row.norm }}
                        </template>
                      </span>
                    </div>
                  </td>

                  <!-- 5. Poliklinik & Dokter -->
                  <td class="py-3.5 px-4">
                    <div class="flex flex-col">
                      <span class="font-bold text-[13px] text-[#1F1A1D]">
                        {{ row.poli }}
                      </span>
                      <span class="text-[11px] text-[#7E7379] mt-0.5">
                        {{ row.dokter }}
                      </span>
                    </div>
                  </td>

                  <!-- 6. Pendaftaran (Online Booking / Walk-in Loket) -->
                  <td class="py-3.5 px-4 whitespace-nowrap">
                    <!-- Online Booking -->
                    <span
                      v-if="row.pendaftaran === 'Online Booking'"
                      class="inline-flex items-center gap-1.5 text-[11.5px] font-semibold text-[#6D314F]"
                    >
                      <svg class="w-3.5 h-3.5 text-[#6D314F]" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                        <rect x="5" y="2" width="14" height="20" rx="2" ry="2" />
                        <line x1="12" y1="18" x2="12.01" y2="18" />
                      </svg>
                      <span>Online Booking</span>
                    </span>

                    <!-- Walk-in Loket -->
                    <span
                      v-else
                      class="inline-flex items-center gap-1.5 text-[11.5px] font-semibold text-[#55464D]"
                    >
                      <svg class="w-3.5 h-3.5 text-[#7E7379]" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                        <path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2" />
                        <circle cx="9" cy="7" r="4" />
                      </svg>
                      <span>Walk-in Loket</span>
                    </span>
                  </td>

                  <!-- 7. Status Layanan -->
                  <td class="py-3.5 px-4 text-center whitespace-nowrap">
                    <!-- Status Selesai -->
                    <span
                      v-if="row.status === 'Selesai'"
                      class="bg-[#ECFDF5] text-[#059669] text-[11px] font-bold px-2.5 py-1 rounded-full inline-flex items-center gap-1"
                    >
                      <svg class="w-3 h-3" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5">
                        <polyline points="20 6 9 17 4 12" />
                      </svg>
                      <span>Selesai</span>
                    </span>

                    <!-- Status Sedang Menunggu -->
                    <span
                      v-else-if="row.status === 'Sedang Menunggu'"
                      class="bg-[#FFFBEB] text-[#D97706] text-[11px] font-bold px-2.5 py-1 rounded-full inline-flex items-center gap-1"
                    >
                      <svg class="w-3 h-3" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                        <circle cx="12" cy="12" r="10" />
                        <polyline points="12 6 12 12 16 14" />
                      </svg>
                      <span>Sedang Menunggu</span>
                    </span>

                    <!-- Status Batal / Dilewati -->
                    <span
                      v-else
                      class="bg-[#FFF0F5] text-[#BE123C] text-[11px] font-bold px-2.5 py-1 rounded-full inline-flex items-center gap-1"
                    >
                      <svg class="w-3 h-3" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5">
                        <line x1="18" y1="6" x2="6" y2="18" />
                        <line x1="6" y1="6" x2="18" y2="18" />
                      </svg>
                      <span>Batal / Dilewati</span>
                    </span>
                  </td>
                </tr>

                <!-- Baris Kosong (Simulasi Kosong) -->
                <tr v-if="paginatedVisits.length === 0">
                  <td colspan="7" class="text-center py-12">
                    <div class="flex flex-col items-center justify-center gap-2">
                      <div class="w-12 h-12 rounded-full bg-[#FFF0F5] text-[#6D314F] flex items-center justify-center">
                        <svg class="w-6 h-6" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                          <rect x="3" y="4" width="18" height="18" rx="2" ry="2" />
                          <line x1="9" y1="9" x2="15" y2="15" />
                          <line x1="15" y1="9" x2="9" y2="15" />
                        </svg>
                      </div>
                      <h4 class="text-[14px] font-bold text-[#1F1A1D] m-0">Tidak Ada Data Kunjungan Pasien</h4>
                      <p class="text-[12px] text-[#7E7379] m-0">
                        Tidak ditemukan antrean pasien untuk kriteria filter atau tanggal yang dipilih.
                      </p>
                    </div>
                  </td>
                </tr>
              </tbody>
            </table>
          </div>

          <!-- Pagination Tabel -->
          <div class="p-4 border-t border-[#F4E2EB] flex flex-col sm:flex-row items-center justify-between gap-3 text-[12px] text-[#7E7379] print:hidden">
            <span>
              Menampilkan {{ filteredVisits.length > 0 ? (currentPage - 1) * itemsPerPage + 1 : 0 }} – {{ Math.min(currentPage * itemsPerPage, filteredVisits.length) }} dari {{ filteredVisits.length }} total kunjungan
            </span>

            <!-- Tombol Navigasi Halaman -->
            <div class="flex items-center gap-1.5" v-if="totalPages > 1">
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

<style>
@media print {
  body {
    background: white !important;
  }
}
</style>
