export const drawRoundedRect = (ctx, x, y, width, height, radius) => {
  const r = Math.min(radius, width / 2, height / 2)
  ctx.beginPath()
  ctx.moveTo(x + r, y)
  ctx.arcTo(x + width, y, x + width, y + height, r)
  ctx.arcTo(x + width, y + height, x, y + height, r)
  ctx.arcTo(x, y + height, x, y, r)
  ctx.arcTo(x, y, x + width, y, r)
  ctx.closePath()
}

export const wrapCanvasLines = (ctx, text, maxWidth) => {
  const words = String(text || '-').split(/\s+/)
  const lines = []
  let current = ''
  for (const word of words) {
    const candidate = current ? `${current} ${word}` : word
    if (ctx.measureText(candidate).width <= maxWidth) {
      current = candidate
    } else {
      if (current) lines.push(current)
      current = word
    }
  }
  if (current) lines.push(current)
  return lines.length ? lines : ['-']
}

// Menggambar pola QR visual deterministik berdasarkan kode registrasi pada canvas
const drawTicketQrPattern = (ctx, x, y, size, seedText) => {
  const modules = 21
  const cell = size / modules

  ctx.fillStyle = '#FFFFFF'
  drawRoundedRect(ctx, x - 12, y - 12, size + 24, size + 24, 16)
  ctx.fill()
  ctx.lineWidth = 2
  ctx.strokeStyle = '#E8D5DF'
  ctx.stroke()

  const drawFinder = (col, row) => {
    const fx = x + col * cell
    const fy = y + row * cell
    ctx.fillStyle = '#1F1A1D'
    ctx.fillRect(fx, fy, cell * 7, cell * 7)
    ctx.fillStyle = '#FFFFFF'
    ctx.fillRect(fx + cell, fy + cell, cell * 5, cell * 5)
    ctx.fillStyle = '#1F1A1D'
    ctx.fillRect(fx + cell * 2, fy + cell * 2, cell * 3, cell * 3)
  }

  drawFinder(0, 0)
  drawFinder(modules - 7, 0)
  drawFinder(0, modules - 7)

  let hash = 2166136261
  const str = String(seedText || 'KLINIKU')
  for (let i = 0; i < str.length; i++) {
    hash ^= str.charCodeAt(i)
    hash = Math.imul(hash, 16777619)
  }

  ctx.fillStyle = '#1F1A1D'
  for (let r = 0; r < modules; r++) {
    for (let c = 0; c < modules; c++) {
      const inTopLeft = r < 8 && c < 8
      const inTopRight = r < 8 && c >= modules - 8
      const inBottomLeft = r >= modules - 8 && c < 8
      if (inTopLeft || inTopRight || inBottomLeft) continue

      // Timing pattern
      if (r === 6 || c === 6) {
        if ((r + c) % 2 === 0) {
          ctx.fillRect(x + c * cell, y + r * cell, Math.ceil(cell), Math.ceil(cell))
        }
        continue
      }

      hash ^= (r * 31 + c * 17)
      hash = Math.imul(hash, 16777619)
      if ((hash >>> 0) % 10 < 5) {
        ctx.fillRect(x + c * cell, y + r * cell, Math.ceil(cell), Math.ceil(cell))
      }
    }
  }
}

export const base64ToUint8Array = (base64) => {
  const binary = atob(base64)
  const bytes = new Uint8Array(binary.length)
  for (let i = 0; i < binary.length; i++) {
    bytes[i] = binary.charCodeAt(i)
  }
  return bytes
}

/**
 * Membungkus satu atau lebih gambar halaman JPEG ke dalam file PDF valid (%PDF-1.4).
 */
export const buildMultiPageJpegPdfBlob = (
  pages,
  { pageWidth = 595.28, pageHeight = 841.89, margin = 36 } = {}
) => {
  const encoder = new TextEncoder()
  const parts = []
  let byteLength = 0
  const offsets = [0]

  const pushStr = (str) => {
    const bytes = encoder.encode(str)
    parts.push(bytes)
    byteLength += bytes.length
  }

  const pushBytes = (bytes) => {
    parts.push(bytes)
    byteLength += bytes.length
  }

  const pageObjIds = pages.map((_, idx) => 3 + idx * 3)

  pushStr('%PDF-1.4\n%\xE2\xE3\xCF\xD3\n')

  offsets[1] = byteLength
  pushStr('1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n')

  offsets[2] = byteLength
  pushStr(
    `2 0 obj\n<< /Type /Pages /Kids [${pageObjIds.map((id) => `${id} 0 R`).join(' ')}] /Count ${pages.length} >>\nendobj\n`
  )

  const maxDrawW = pageWidth - margin * 2
  const maxDrawH = pageHeight - margin * 2

  pages.forEach((page, idx) => {
    const pageObjId = 3 + idx * 3
    const imgObjId = pageObjId + 1
    const contentObjId = pageObjId + 2

    const aspectRatio = page.width / page.height
    let drawW = maxDrawW
    let drawH = drawW / aspectRatio
    if (drawH > maxDrawH) {
      drawH = maxDrawH
      drawW = drawH * aspectRatio
    }

    const offsetX = (pageWidth - drawW) / 2
    const offsetY = (pageHeight - drawH) / 2
    const contentStream = `q\n${drawW.toFixed(2)} 0 0 ${drawH.toFixed(2)} ${offsetX.toFixed(2)} ${offsetY.toFixed(2)} cm\n/Im1 Do\nQ\n`
    const contentBytes = encoder.encode(contentStream)

    offsets[pageObjId] = byteLength
    pushStr(
      `${pageObjId} 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 ${pageWidth.toFixed(2)} ${pageHeight.toFixed(2)}] /Resources << /XObject << /Im1 ${imgObjId} 0 R >> >> /Contents ${contentObjId} 0 R >>\nendobj\n`
    )

    offsets[imgObjId] = byteLength
    pushStr(
      `${imgObjId} 0 obj\n<< /Type /XObject /Subtype /Image /Width ${page.width} /Height ${page.height} /ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /DCTDecode /Length ${page.jpegBytes.length} >>\nstream\n`
    )
    pushBytes(page.jpegBytes)
    pushStr('\nendstream\nendobj\n')

    offsets[contentObjId] = byteLength
    pushStr(`${contentObjId} 0 obj\n<< /Length ${contentBytes.length} >>\nstream\n`)
    pushBytes(contentBytes)
    pushStr('endstream\nendobj\n')
  })

  const xrefOffset = byteLength
  pushStr(`xref\n0 ${offsets.length}\n`)
  pushStr('0000000000 65535 f \n')
  for (let i = 1; i < offsets.length; i++) {
    pushStr(`${String(offsets[i]).padStart(10, '0')} 00000 n \n`)
  }
  pushStr(`trailer\n<< /Size ${offsets.length} /Root 1 0 R >>\nstartxref\n${xrefOffset}\n%%EOF`)

  return new Blob(parts, { type: 'application/pdf' })
}

/**
 * Membungkus gambar JPEG resolusi tinggi ke dalam file PDF 1 halaman (ukuran A4 portrait)
 * secara langsung di browser tanpa memerlukan library eksternal.
 */
export const buildSinglePageJpegPdfBlob = (jpegBytes, imgWidthPx, imgHeightPx) => {
  return buildMultiPageJpegPdfBlob([{ jpegBytes, width: imgWidthPx, height: imgHeightPx }], {
    pageWidth: 595.28,
    pageHeight: 841.89,
    margin: 36,
  })
}

/**
 * Membuat dan langsung mengunduh file E-Tiket KLINIKU dalam format PDF (.pdf)
 * 1 halaman yang rapi tanpa elemen navigasi/halaman web.
 */
export const downloadTicketPdf = ({
  nomorAntrean = '-',
  kodeRegistrasi = '-',
  namaPasien = 'Pasien',
  tanggal = '-',
  dokter = '-',
  poli = '-',
  jamPraktek = '-',
  lokasiRuang = '-',
  keluhan = '',
}) => {
  const width = 820
  const outerPad = 36
  const cardW = width - outerPad * 2

  const rows = [
    { label: 'Nama Pasien', value: namaPasien || 'Pasien' },
    { label: 'Tanggal Kunjungan', value: tanggal || '-' },
    { label: 'Poliklinik', value: poli || '-' },
    { label: 'Dokter', value: dokter || '-' },
    { label: 'Waktu Praktek', value: jamPraktek || '-' },
    { label: 'Lokasi Ruang', value: lokasiRuang || poli || '-' },
  ]

  if (keluhan && String(keluhan).trim() && String(keluhan).trim() !== '-') {
    rows.push({ label: 'Keluhan Awal', value: String(keluhan).trim() })
  }

  const measureCanvas = document.createElement('canvas')
  const mCtx = measureCanvas.getContext('2d')
  if (!mCtx) {
    throw new Error('Browser tidak mendukung pembuatan PDF tiket.')
  }

  mCtx.font = '700 21px system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif'
  const rowLayouts = rows.map((row) => {
    const lines = wrapCanvasLines(mCtx, row.value, cardW - 290)
    return {
      ...row,
      lines,
      height: Math.max(46, lines.length * 28 + 20),
    }
  })

  const rowsTotalHeight = rowLayouts.reduce((sum, item) => sum + item.height, 0)
  const headerBlockHeight = 528
  const footerBlockHeight = 114
  const height = outerPad * 2 + headerBlockHeight + rowsTotalHeight + footerBlockHeight

  const scale = 2
  const canvas = document.createElement('canvas')
  canvas.width = width * scale
  canvas.height = height * scale
  const ctx = canvas.getContext('2d')
  if (!ctx) {
    throw new Error('Browser tidak mendukung pembuatan PDF tiket.')
  }
  ctx.scale(scale, scale)

  // Latar belakang dasar putih bersih (penting untuk PDF JPEG tanpa alpha)
  ctx.fillStyle = '#FFFFFF'
  ctx.fillRect(0, 0, width, height)

  // Latar lembut area e-tiket
  drawRoundedRect(ctx, 12, 12, width - 24, height - 24, 30)
  ctx.fillStyle = '#FFF7FA'
  ctx.fill()

  // Card tiket utama
  drawRoundedRect(ctx, outerPad, outerPad, cardW, height - outerPad * 2, 26)
  ctx.fillStyle = '#FFFFFF'
  ctx.fill()
  ctx.lineWidth = 2
  ctx.strokeStyle = '#E8C6D6'
  ctx.stroke()

  // Header Maroon KLINIKU
  const headerY = outerPad + 24
  drawRoundedRect(ctx, outerPad + 24, headerY, cardW - 48, 92, 18)
  ctx.fillStyle = '#6D314F'
  ctx.fill()

  ctx.fillStyle = '#FFFFFF'
  ctx.font = '800 28px system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif'
  ctx.textAlign = 'left'
  ctx.fillText('KLINIKU', outerPad + 48, headerY + 42)

  ctx.fillStyle = '#FBCDE4'
  ctx.font = '600 15px system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif'
  ctx.fillText('Layanan Pasien Terpadu • E-Tiket Antrean Resmi', outerPad + 48, headerY + 68)

  // Badge status kanan atas
  drawRoundedRect(ctx, width - outerPad - 178, headerY + 28, 130, 34, 17)
  ctx.fillStyle = '#EAFBF3'
  ctx.fill()
  ctx.fillStyle = '#059669'
  ctx.font = '800 13px system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif'
  ctx.textAlign = 'center'
  ctx.fillText('TERDAFTAR', width - outerPad - 113, headerY + 50)

  // Area Nomor Antrean + QR Code
  const qrSectionY = headerY + 114
  drawRoundedRect(ctx, outerPad + 24, qrSectionY, cardW - 48, 356, 20)
  ctx.fillStyle = '#FFF9FC'
  ctx.fill()
  ctx.lineWidth = 1.5
  ctx.strokeStyle = '#F3DCE7'
  ctx.stroke()

  ctx.textAlign = 'center'
  ctx.fillStyle = '#7E7379'
  ctx.font = '700 14px system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif'
  ctx.fillText('NOMOR ANTREAN & KODE BOOKING', width / 2, qrSectionY + 34)

  // Pill Nomor Antrean
  drawRoundedRect(ctx, width / 2 - 115, qrSectionY + 48, 230, 62, 14)
  ctx.fillStyle = '#FBCDE4'
  ctx.fill()
  ctx.fillStyle = '#6D314F'
  ctx.font = '900 34px system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif'
  ctx.fillText(String(nomorAntrean || '-'), width / 2, qrSectionY + 90)

  // QR Code visual
  const qrSize = 148
  drawTicketQrPattern(ctx, width / 2 - qrSize / 2, qrSectionY + 132, qrSize, kodeRegistrasi || nomorAntrean)

  ctx.fillStyle = '#4A3B42'
  ctx.font = '700 15px ui-monospace, SFMono-Regular, Menlo, monospace'
  ctx.fillText(String(kodeRegistrasi || '-'), width / 2, qrSectionY + 314)

  ctx.fillStyle = '#8E8489'
  ctx.font = '700 12px system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif'
  ctx.fillText('SCAN ATAU TUNJUKKAN KODE INI DI LOKET PENDAFTARAN', width / 2, qrSectionY + 338)

  // Garis sobek tiket (dashed + lekukan kanan/kiri)
  let cursorY = qrSectionY + 382
  ctx.save()
  ctx.setLineDash([9, 7])
  ctx.strokeStyle = '#DEC5D1'
  ctx.lineWidth = 2
  ctx.beginPath()
  ctx.moveTo(outerPad + 16, cursorY)
  ctx.lineTo(width - outerPad - 16, cursorY)
  ctx.stroke()
  ctx.restore()

  // Lekukan setengah lingkaran efek tiket
  ctx.fillStyle = '#FFF7FA'
  ctx.beginPath()
  ctx.arc(outerPad, cursorY, 14, -Math.PI / 2, Math.PI / 2)
  ctx.fill()
  ctx.beginPath()
  ctx.arc(width - outerPad, cursorY, 14, Math.PI / 2, -Math.PI / 2)
  ctx.fill()

  cursorY += 36

  // Detail Rows
  for (let i = 0; i < rowLayouts.length; i++) {
    const row = rowLayouts[i]
    ctx.textAlign = 'left'
    ctx.fillStyle = '#7E7379'
    ctx.font = '600 19px system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif'
    ctx.fillText(row.label, outerPad + 32, cursorY)

    ctx.textAlign = 'right'
    ctx.fillStyle = '#1F1A1D'
    ctx.font = '700 20px system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif'
    row.lines.forEach((line, lineIdx) => {
      ctx.fillText(line, width - outerPad - 32, cursorY + lineIdx * 28)
    })

    cursorY += row.height
    if (i < rowLayouts.length - 1) {
      ctx.strokeStyle = '#F5EDF1'
      ctx.lineWidth = 1.5
      ctx.beginPath()
      ctx.moveTo(outerPad + 32, cursorY - 14)
      ctx.lineTo(width - outerPad - 32, cursorY - 14)
      ctx.stroke()
    }
  }

  // Footer note
  const footerY = height - outerPad - 82
  drawRoundedRect(ctx, outerPad + 24, footerY, cardW - 48, 56, 14)
  ctx.fillStyle = '#FCE3EE'
  ctx.fill()
  ctx.textAlign = 'center'
  ctx.fillStyle = '#6D314F'
  ctx.font = '600 14.5px system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif'
  ctx.fillText(
    'Harap datang 15 menit sebelum jadwal praktek dimulai dan tunjukkan e-tiket ini kepada petugas.',
    width / 2,
    footerY + 34
  )

  const dataUrl = canvas.toDataURL('image/jpeg', 0.95)
  const base64 = dataUrl.split(',')[1]
  const jpegBytes = base64ToUint8Array(base64)
  const pdfBlob = buildSinglePageJpegPdfBlob(jpegBytes, canvas.width, canvas.height)

  const safeCode = String(nomorAntrean || 'antrean').replace(/[^a-zA-Z0-9_-]/g, '') || 'antrean'
  const filename = `e-tiket-kliniku-${safeCode}.pdf`
  const blobUrl = URL.createObjectURL(pdfBlob)

  const link = document.createElement('a')
  link.href = blobUrl
  link.download = filename
  document.body.appendChild(link)
  link.click()
  document.body.removeChild(link)

  setTimeout(() => URL.revokeObjectURL(blobUrl), 1500)
  return filename
}
