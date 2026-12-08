import {
  base64ToUint8Array,
  buildMultiPageJpegPdfBlob,
  drawRoundedRect,
  wrapCanvasLines,
} from './ticketPdf.js'

const triggerPdfDownload = (blob, filename) => {
  const url = URL.createObjectURL(blob)
  const link = document.createElement('a')
  link.href = url
  link.download = filename
  document.body.appendChild(link)
  link.click()
  document.body.removeChild(link)
  setTimeout(() => URL.revokeObjectURL(url), 1500)
}

/**
 * Menghasilkan dan langsung mengunduh file PDF Resume Medis Elektronik pasien
 * berukuran A4 portrait (mendukung lanjutan ke halaman berikutnya bila konten panjang).
 */
export const downloadMedicalResumePdf = (record, { namaPasien = '' } = {}) => {
  if (!record) {
    throw new Error('Data rekam medis tidak tersedia.')
  }

  const pageW = 820
  const pageH = 1160
  const margin = 44
  const contentW = pageW - margin * 2
  const scale = 2
  const footerReserved = 48
  const bottomLimit = pageH - margin - footerReserved

  const measureCanvas = document.createElement('canvas')
  const mCtx = measureCanvas.getContext('2d')
  if (!mCtx) {
    throw new Error('Browser tidak mendukung pembuatan PDF resume medis.')
  }

  const fontBody = '500 13.5px system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif'
  const fontBold = '700 13.5px system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif'

  const noRm = record.noRm || 'RM-KLINIKU'
  const tanggal = record.tanggal || '-'
  const poli = record.poli || '-'
  const dokter = record.dokter || '-'
  const keluhan = record.keluhan && record.keluhan !== '-' ? record.keluhan : '-'

  const tv = record.tandaVital || {}
  const vitalItems = [
    { label: 'Tekanan Darah', value: tv.tekananDarah || '-' },
    { label: 'Denyut Nadi', value: tv.nadi || '-' },
    { label: 'Suhu Tubuh', value: tv.suhu || '-' },
    { label: 'Berat Badan', value: tv.beratBadan || '-' },
  ]

  const diagnosaList =
    Array.isArray(record.diagnosaDetail) && record.diagnosaDetail.length > 0
      ? record.diagnosaDetail
      : [{ kode: 'ICD-10', nama: record.diagnosa || '-' }]

  const tindakanList =
    Array.isArray(record.tindakan) && record.tindakan.length > 0
      ? record.tindakan
      : ['Tidak ada tindakan medis khusus']

  const resepList =
    Array.isArray(record.resepObat) && record.resepObat.length > 0
      ? record.resepObat
      : [{ nama: 'Tidak ada resep obat', aturan: '-' }]

  const catatanText = record.catatanDokter && String(record.catatanDokter).trim()
    ? String(record.catatanDokter).trim()
    : '-'

  // Bangun blok-blok vertikal terukur agar bisa dibagi ke multi-halaman secara rapi
  const blocks = []

  // Blok 1: Informasi Kunjungan & Pasien
  const infoRows = [
    ...(namaPasien ? [{ label: 'Nama Pasien', value: namaPasien }] : []),
    { label: 'No. Rekam Medis', value: noRm },
    { label: 'Tanggal Kunjungan', value: tanggal },
    { label: 'Poliklinik', value: poli },
    { label: 'Dokter Pemeriksa', value: dokter },
    { label: 'Keluhan Utama', value: keluhan },
  ]
  mCtx.font = fontBold
  const infoLayouts = infoRows.map((row) => {
    const lines = wrapCanvasLines(mCtx, row.value, contentW - 220)
    return { ...row, lines, height: Math.max(26, lines.length * 19 + 8) }
  })
  const infoBlockH = 44 + infoLayouts.reduce((sum, r) => sum + r.height, 0) + 12
  blocks.push({ type: 'info', height: infoBlockH, infoLayouts })

  // Blok 2: Tanda-Tanda Vital
  blocks.push({ type: 'vitals', height: 108, vitalItems })

  // Blok 3: Diagnosa ICD-10
  mCtx.font = fontBody
  const diagLayouts = diagnosaList.map((d) => {
    const label = d.kode && d.kode !== 'ICD-10' ? `[${d.kode}] ${d.nama || '-'}` : d.nama || '-'
    const lines = wrapCanvasLines(mCtx, label, contentW - 44)
    return { lines, height: lines.length * 20 + 6 }
  })
  blocks.push({
    type: 'bullets',
    title: 'DIAGNOSA (ICD-10)',
    items: diagLayouts,
    height: 46 + diagLayouts.reduce((s, x) => s + x.height, 0) + 12,
  })

  // Blok 4: Tindakan Medis
  mCtx.font = fontBody
  const tindakanLayouts = tindakanList.map((t) => {
    const lines = wrapCanvasLines(mCtx, t, contentW - 56)
    return { lines, height: lines.length * 20 + 6 }
  })
  blocks.push({
    type: 'bullets',
    title: 'TINDAKAN MEDIS',
    items: tindakanLayouts,
    height: 46 + tindakanLayouts.reduce((s, x) => s + x.height, 0) + 12,
  })

  // Blok 5: Resep Obat
  const resepLayouts = resepList.map((obat) => {
    mCtx.font = fontBold
    const nameLines = wrapCanvasLines(mCtx, obat.nama || '-', contentW - 56)
    mCtx.font = fontBody
    const ruleLines =
      obat.aturan && obat.aturan !== '-'
        ? wrapCanvasLines(mCtx, `Aturan pakai: ${obat.aturan}`, contentW - 56)
        : []
    return {
      nameLines,
      ruleLines,
      height: nameLines.length * 19 + ruleLines.length * 18 + 12,
    }
  })
  blocks.push({
    type: 'resep',
    title: 'RESEP OBAT & TERAPI',
    items: resepLayouts,
    height: 46 + resepLayouts.reduce((s, x) => s + x.height, 0) + 12,
  })

  // Blok 6: Catatan Dokter
  mCtx.font = fontBody
  const noteLines = wrapCanvasLines(mCtx, catatanText, contentW - 44)
  blocks.push({
    type: 'note',
    title: 'CATATAN & EDUKASI DOKTER',
    lines: noteLines,
    height: 46 + noteLines.length * 20 + 18,
  })

  // Bagi blok ke halaman A4 portrait
  const pages = []
  let idx = 0
  let pageNum = 0
  while (idx < blocks.length) {
    let cursorY = pageNum === 0 ? margin + 104 : margin + 48
    const pageBlocks = []
    while (idx < blocks.length) {
      const blk = blocks[idx]
      if (pageBlocks.length > 0 && cursorY + blk.height > bottomLimit) {
        break
      }
      pageBlocks.push(blk)
      cursorY += blk.height + 14
      idx++
    }
    pages.push(pageBlocks)
    pageNum++
  }

  const totalPages = pages.length
  const renderedPages = pages.map((pageBlocks, pageIdx) => {
    const canvas = document.createElement('canvas')
    canvas.width = pageW * scale
    canvas.height = pageH * scale
    const ctx = canvas.getContext('2d')
    if (!ctx) {
      throw new Error('Browser tidak mendukung pembuatan PDF resume medis.')
    }
    ctx.scale(scale, scale)

    ctx.fillStyle = '#FFFFFF'
    ctx.fillRect(0, 0, pageW, pageH)

    let y = margin

    if (pageIdx === 0) {
      // Kop Resume Medis KLINIKU
      drawRoundedRect(ctx, margin, y, contentW, 82, 14)
      ctx.fillStyle = '#6D314F'
      ctx.fill()

      ctx.textAlign = 'left'
      ctx.fillStyle = '#FFFFFF'
      ctx.font = '800 22px system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif'
      ctx.fillText('KLINIKU — RESUME MEDIS ELEKTRONIK', margin + 22, y + 36)

      ctx.fillStyle = '#FBCDE4'
      ctx.font = '600 13px system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif'
      ctx.fillText('Layanan Pasien Terpadu • Ringkasan Rekam Medis Resmi Pasien', margin + 22, y + 60)

      y += 102
    } else {
      ctx.textAlign = 'left'
      ctx.fillStyle = '#6D314F'
      ctx.font = '800 14px system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif'
      ctx.fillText(`KLINIKU — Resume Medis Elektronik (${noRm})`, margin, y + 18)

      ctx.strokeStyle = '#E8C6D6'
      ctx.lineWidth = 1
      ctx.beginPath()
      ctx.moveTo(margin, y + 28)
      ctx.lineTo(margin + contentW, y + 28)
      ctx.stroke()

      y += 44
    }

    pageBlocks.forEach((blk) => {
      drawRoundedRect(ctx, margin, y, contentW, blk.height, 14)
      ctx.fillStyle = '#FFFFFF'
      ctx.fill()
      ctx.lineWidth = 1.4
      ctx.strokeStyle = '#E5D1DC'
      ctx.stroke()

      if (blk.type === 'info') {
        ctx.textAlign = 'left'
        ctx.fillStyle = '#6D314F'
        ctx.font = '800 12px system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif'
        ctx.fillText('INFORMASI KUNJUNGAN & PASIEN', margin + 18, y + 26)

        let ry = y + 48
        blk.infoLayouts.forEach((row) => {
          ctx.textAlign = 'left'
          ctx.fillStyle = '#6B5E65'
          ctx.font = '600 13px system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif'
          ctx.fillText(row.label, margin + 18, ry)

          ctx.fillStyle = '#1F1A1D'
          ctx.font = fontBold
          row.lines.forEach((line, lIdx) => {
            ctx.fillText(line, margin + 190, ry + lIdx * 19)
          })
          ry += row.height
        })
      } else if (blk.type === 'vitals') {
        ctx.textAlign = 'left'
        ctx.fillStyle = '#6D314F'
        ctx.font = '800 12px system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif'
        ctx.fillText('TANDA-TANDA VITAL', margin + 18, y + 26)

        const gap = 12
        const innerW = contentW - 36
        const boxW = (innerW - gap * 3) / 4
        blk.vitalItems.forEach((v, vIdx) => {
          const bx = margin + 18 + vIdx * (boxW + gap)
          const by = y + 38
          drawRoundedRect(ctx, bx, by, boxW, 54, 10)
          ctx.fillStyle = '#FFF7FA'
          ctx.fill()
          ctx.lineWidth = 1
          ctx.strokeStyle = '#F2CEDD'
          ctx.stroke()

          ctx.textAlign = 'center'
          ctx.fillStyle = '#7E7379'
          ctx.font = '600 11px system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif'
          ctx.fillText(v.label, bx + boxW / 2, by + 20)

          ctx.fillStyle = '#1F1A1D'
          ctx.font = '800 14px system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif'
          ctx.fillText(String(v.value || '-'), bx + boxW / 2, by + 42)
        })
      } else if (blk.type === 'bullets') {
        ctx.textAlign = 'left'
        ctx.fillStyle = '#6D314F'
        ctx.font = '800 12px system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif'
        ctx.fillText(blk.title, margin + 18, y + 26)

        let by = y + 48
        ctx.fillStyle = '#1F1A1D'
        ctx.font = fontBody
        blk.items.forEach((item) => {
          ctx.fillText('•', margin + 18, by)
          item.lines.forEach((line, lIdx) => {
            ctx.fillText(line, margin + 32, by + lIdx * 20)
          })
          by += item.height
        })
      } else if (blk.type === 'resep') {
        ctx.textAlign = 'left'
        ctx.fillStyle = '#6D314F'
        ctx.font = '800 12px system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif'
        ctx.fillText(blk.title, margin + 18, y + 26)

        let ry = y + 48
        blk.items.forEach((obat, oIdx) => {
          ctx.fillStyle = '#6D314F'
          ctx.font = fontBold
          ctx.fillText(`${oIdx + 1}.`, margin + 18, ry)
          obat.nameLines.forEach((line, lIdx) => {
            ctx.fillText(line, margin + 38, ry + lIdx * 19)
          })
          ry += obat.nameLines.length * 19

          if (obat.ruleLines.length > 0) {
            ctx.fillStyle = '#55464D'
            ctx.font = fontBody
            obat.ruleLines.forEach((line, lIdx) => {
              ctx.fillText(line, margin + 38, ry + lIdx * 18)
            })
            ry += obat.ruleLines.length * 18
          }
          ry += 12
        })
      } else if (blk.type === 'note') {
        ctx.textAlign = 'left'
        ctx.fillStyle = '#6D314F'
        ctx.font = '800 12px system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif'
        ctx.fillText(blk.title, margin + 18, y + 26)

        ctx.fillStyle = '#2D2428'
        ctx.font = fontBody
        let ny = y + 48
        blk.lines.forEach((line) => {
          ctx.fillText(line, margin + 18, ny)
          ny += 20
        })
      }

      y += blk.height + 14
    })

    // Footer halaman
    const footerY = pageH - margin - 10
    ctx.strokeStyle = '#E8C6D6'
    ctx.lineWidth = 1
    ctx.beginPath()
    ctx.moveTo(margin, footerY - 16)
    ctx.lineTo(margin + contentW, footerY - 16)
    ctx.stroke()

    ctx.textAlign = 'left'
    ctx.fillStyle = '#7E7379'
    ctx.font = '500 11px system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif'
    ctx.fillText('Dokumen Resume Medis Elektronik — Portal Pasien KLINIKU', margin, footerY)

    ctx.textAlign = 'right'
    ctx.fillText(`Halaman ${pageIdx + 1} dari ${totalPages}`, margin + contentW, footerY)

    const dataUrl = canvas.toDataURL('image/jpeg', 0.94)
    const jpegBytes = base64ToUint8Array(dataUrl.split(',')[1])
    return { jpegBytes, width: canvas.width, height: canvas.height }
  })

  const pdfBlob = buildMultiPageJpegPdfBlob(renderedPages, {
    pageWidth: 595.28,
    pageHeight: 841.89,
    margin: 24,
  })
  const safeRm = String(noRm).replace(/[^a-zA-Z0-9_-]/g, '') || 'rm-kliniku'
  const filename = `resume-medis-${safeRm}.pdf`
  triggerPdfDownload(pdfBlob, filename)
  return filename
}
