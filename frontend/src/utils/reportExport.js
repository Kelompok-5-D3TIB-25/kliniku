import {
  base64ToUint8Array,
  buildMultiPageJpegPdfBlob,
  wrapCanvasLines,
} from './ticketPdf.js'

const triggerBlobDownload = (blob, filename) => {
  const url = URL.createObjectURL(blob)
  const link = document.createElement('a')
  link.href = url
  link.download = filename
  document.body.appendChild(link)
  link.click()
  document.body.removeChild(link)
  setTimeout(() => URL.revokeObjectURL(url), 1500)
}

// =========================================================================
// 1. EXPORT EXCEL (.xlsx) ASLI — OOXML ZIP (STORE) TANPA DEPENDENSI EKSTERNAL
// =========================================================================

const CRC32_TABLE = (() => {
  const table = new Uint32Array(256)
  for (let i = 0; i < 256; i++) {
    let c = i
    for (let k = 0; k < 8; k++) {
      c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1
    }
    table[i] = c >>> 0
  }
  return table
})()

const computeCrc32 = (bytes) => {
  let crc = 0xffffffff
  for (let i = 0; i < bytes.length; i++) {
    crc = CRC32_TABLE[(crc ^ bytes[i]) & 0xff] ^ (crc >>> 8)
  }
  return (crc ^ 0xffffffff) >>> 0
}

const createZipBlob = (files, mimeType) => {
  const encoder = new TextEncoder()
  const localParts = []
  const centralParts = []
  let localOffset = 0

  for (const file of files) {
    const nameBytes = encoder.encode(file.name)
    const dataBytes =
      file.content instanceof Uint8Array ? file.content : encoder.encode(String(file.content))
    const crc = computeCrc32(dataBytes)

    // Local File Header (30 bytes + filename)
    const localHeader = new ArrayBuffer(30)
    const lhView = new DataView(localHeader)
    lhView.setUint32(0, 0x04034b50, true) // signature
    lhView.setUint16(4, 20, true) // version needed
    lhView.setUint16(6, 0x0800, true) // UTF-8 flag
    lhView.setUint16(8, 0, true) // compression: STORE (0)
    lhView.setUint16(10, 0, true) // mod time
    lhView.setUint16(12, 0x5421, true) // mod date
    lhView.setUint32(14, crc, true)
    lhView.setUint32(18, dataBytes.length, true)
    lhView.setUint32(22, dataBytes.length, true)
    lhView.setUint16(26, nameBytes.length, true)
    lhView.setUint16(28, 0, true)

    localParts.push(new Uint8Array(localHeader), nameBytes, dataBytes)

    // Central Directory Header (46 bytes + filename)
    const centralHeader = new ArrayBuffer(46)
    const chView = new DataView(centralHeader)
    chView.setUint32(0, 0x02014b50, true)
    chView.setUint16(4, 20, true)
    chView.setUint16(6, 20, true)
    chView.setUint16(8, 0x0800, true)
    chView.setUint16(10, 0, true)
    chView.setUint16(12, 0, true)
    chView.setUint16(14, 0x5421, true)
    chView.setUint32(16, crc, true)
    chView.setUint32(20, dataBytes.length, true)
    chView.setUint32(24, dataBytes.length, true)
    chView.setUint16(28, nameBytes.length, true)
    chView.setUint16(30, 0, true)
    chView.setUint16(32, 0, true)
    chView.setUint16(34, 0, true)
    chView.setUint16(36, 0, true)
    chView.setUint32(38, 0, true)
    chView.setUint32(42, localOffset, true)

    centralParts.push(new Uint8Array(centralHeader), nameBytes)
    localOffset += 30 + nameBytes.length + dataBytes.length
  }

  let centralSize = 0
  for (const part of centralParts) centralSize += part.length

  const eocd = new ArrayBuffer(22)
  const eocdView = new DataView(eocd)
  eocdView.setUint32(0, 0x06054b50, true)
  eocdView.setUint16(4, 0, true)
  eocdView.setUint16(6, 0, true)
  eocdView.setUint16(8, files.length, true)
  eocdView.setUint16(10, files.length, true)
  eocdView.setUint32(12, centralSize, true)
  eocdView.setUint32(16, localOffset, true)
  eocdView.setUint16(20, 0, true)

  return new Blob([...localParts, ...centralParts, new Uint8Array(eocd)], { type: mimeType })
}

const escapeXml = (str) =>
  String(str ?? '')
    .replace(/[\u0000-\u0008\u000B\u000C\u000E-\u001F]/g, '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&apos;')

const toExcelColName = (index) => {
  let n = index + 1
  let name = ''
  while (n > 0) {
    const rem = (n - 1) % 26
    name = String.fromCharCode(65 + rem) + name
    n = Math.floor((n - 1) / 26)
  }
  return name
}

const makeStringCell = (colIdx, rowNum, value, styleIdx = 0) => {
  const ref = `${toExcelColName(colIdx)}${rowNum}`
  return `<c r="${ref}" t="inlineStr" s="${styleIdx}"><is><t xml:space="preserve">${escapeXml(value)}</t></is></c>`
}

const makeNumberCell = (colIdx, rowNum, value, styleIdx = 0) => {
  const ref = `${toExcelColName(colIdx)}${rowNum}`
  return `<c r="${ref}" t="n" s="${styleIdx}"><v>${Number(value) || 0}</v></c>`
}

export const buildVisitReportXlsxBlob = ({
  visits = [],
  filters = {},
  summary = {},
  adminName = 'Admin Loket',
  exportedAt = '',
}) => {
  const headers = [
    'No.',
    'Tanggal',
    'Waktu',
    'No. Antrean',
    'No. RM',
    'NIK',
    'Nama Pasien',
    'Usia',
    'Tanggal Lahir',
    'Jenis Kelamin',
    'Poliklinik',
    'Dokter',
    'Pendaftaran',
    'Status Layanan',
  ]

  const metaItems = [
    ['Periode Tanggal', filters.tanggalLabel || '-', 'Dicetak Oleh', adminName || 'Admin Loket'],
    ['Poliklinik Tujuan', filters.poliLabel || 'Semua Poli', 'Waktu Ekspor', exportedAt || '-'],
    [
      'Filter Status',
      filters.statusLabel || 'Semua Status',
      'Kata Kunci Cari',
      filters.searchQuery ? `"${filters.searchQuery}"` : '-',
    ],
  ]

  const colWidths = [6, 13, 10, 14, 15, 20, 26, 10, 14, 15, 25, 28, 17, 19]
  visits.forEach((v) => {
    colWidths[6] = Math.min(38, Math.max(colWidths[6], String(v.nama || '').length + 4))
    colWidths[10] = Math.min(36, Math.max(colWidths[10], String(v.poli || '').length + 4))
    colWidths[11] = Math.min(38, Math.max(colWidths[11], String(v.dokter || '').length + 4))
  })

  const rowXmls = []

  // Row 1: Kop Klinik
  rowXmls.push(
    `<row r="1" ht="24" customHeight="1">${makeStringCell(0, 1, 'KLINIKU — LAYANAN KESEHATAN TERPADU', 1)}</row>`
  )
  // Row 2: Judul Laporan Formal
  rowXmls.push(
    `<row r="2" ht="22" customHeight="1">${makeStringCell(0, 2, 'LAPORAN REKAP DATA KUNJUNGAN PASIEN', 2)}</row>`
  )

  // Rows 4-6: Info Filter & Admin
  metaItems.forEach((meta, idx) => {
    const rNum = 4 + idx
    rowXmls.push(
      `<row r="${rNum}" ht="19" customHeight="1">${[
        makeStringCell(0, rNum, meta[0], 2),
        makeStringCell(2, rNum, meta[1], 0),
        makeStringCell(6, rNum, meta[2], 2),
        makeStringCell(8, rNum, meta[3], 0),
      ].join('')}</row>`
    )
  })

  // Row 8: Ringkasan Metrik Formal Polos
  rowXmls.push(
    `<row r="8" ht="21" customHeight="1">${[
      makeStringCell(0, 8, 'Ringkasan:', 2),
      makeStringCell(1, 8, `Total Kunjungan: ${summary.total ?? visits.length} Pasien`, 5),
      makeStringCell(4, 8, `Selesai Diperiksa: ${summary.selesai ?? 0} Pasien`, 5),
      makeStringCell(7, 8, `Batal / Dilewati: ${summary.batal ?? 0} Pasien`, 5),
    ].join('')}</row>`
  )

  // Row 10: Header Tabel
  const headerRowNum = 10
  rowXmls.push(
    `<row r="${headerRowNum}" ht="26" customHeight="1">${headers
      .map((h, colIdx) => makeStringCell(colIdx, headerRowNum, h, 3))
      .join('')}</row>`
  )

  // Rows 11+: Data Kunjungan (Formal Hitam-Putih)
  if (visits.length === 0) {
    const emptyRow = 11
    rowXmls.push(
      `<row r="${emptyRow}" ht="24" customHeight="1">${makeStringCell(
        0,
        emptyRow,
        'Tidak ada data kunjungan pasien untuk filter yang dipilih.',
        5
      )}</row>`
    )
  } else {
    visits.forEach((row, idx) => {
      const rNum = 11 + idx
      const cells = [
        makeNumberCell(0, rNum, row.no ?? idx + 1, 5),
        makeStringCell(1, rNum, row.tanggal || '-', 5),
        makeStringCell(2, rNum, row.waktu || '-', 5),
        makeStringCell(3, rNum, row.noAntrean || '-', 5),
        makeStringCell(4, rNum, row.norm || '-', 5),
        makeStringCell(5, rNum, row.nik || '-', 5),
        makeStringCell(6, rNum, row.nama || '-', 4),
        makeStringCell(7, rNum, row.usia || '-', 5),
        makeStringCell(8, rNum, row.tanggalLahir || '-', 5),
        makeStringCell(9, rNum, row.jenisKelamin || '-', 5),
        makeStringCell(10, rNum, row.poli || '-', 4),
        makeStringCell(11, rNum, row.dokter || '-', 4),
        makeStringCell(12, rNum, row.pendaftaran || '-', 5),
        makeStringCell(13, rNum, row.status || '-', 5),
      ]
      rowXmls.push(`<row r="${rNum}" ht="22" customHeight="1">${cells.join('')}</row>`)
    })
  }

  const lastDataRow = Math.max(headerRowNum, 10 + visits.length)
  const colsXml = colWidths
    .map(
      (w, idx) =>
        `<col min="${idx + 1}" max="${idx + 1}" width="${w}" customWidth="1"/>`
    )
    .join('')

  const merges = [
    '<mergeCell ref="A1:N1"/>',
    '<mergeCell ref="A2:N2"/>',
    '<mergeCell ref="A4:B4"/>',
    '<mergeCell ref="C4:F4"/>',
    '<mergeCell ref="G4:H4"/>',
    '<mergeCell ref="I4:N4"/>',
    '<mergeCell ref="A5:B5"/>',
    '<mergeCell ref="C5:F5"/>',
    '<mergeCell ref="G5:H5"/>',
    '<mergeCell ref="I5:N5"/>',
    '<mergeCell ref="A6:B6"/>',
    '<mergeCell ref="C6:F6"/>',
    '<mergeCell ref="G6:H6"/>',
    '<mergeCell ref="I6:N6"/>',
    '<mergeCell ref="B8:D8"/>',
    '<mergeCell ref="E8:G8"/>',
    '<mergeCell ref="H8:J8"/>',
  ]
  if (visits.length === 0) {
    merges.push('<mergeCell ref="A11:N11"/>')
  }

  const sheetXml = `<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
  <sheetViews>
    <sheetView workbookViewId="0">
      <pane ySplit="10" topLeftCell="A11" activePane="bottomLeft" state="frozen"/>
    </sheetView>
  </sheetViews>
  <sheetFormatPr defaultRowHeight="20"/>
  <cols>${colsXml}</cols>
  <sheetData>${rowXmls.join('')}</sheetData>
  <mergeCells count="${merges.length}">${merges.join('')}</mergeCells>
  <autoFilter ref="A${headerRowNum}:N${lastDataRow}"/>
  <pageSetup orientation="landscape" paperSize="9"/>
</worksheet>`

  const stylesXml = `<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
  <fonts count="3">
    <font><sz val="10"/><color rgb="FF111111"/><name val="Calibri"/></font>
    <font><b/><sz val="13"/><color rgb="FF111111"/><name val="Calibri"/></font>
    <font><b/><sz val="10"/><color rgb="FF111111"/><name val="Calibri"/></font>
  </fonts>
  <fills count="3">
    <fill><patternFill patternType="none"/></fill>
    <fill><patternFill patternType="gray125"/></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FFF3F4F6"/></patternFill></fill>
  </fills>
  <borders count="3">
    <border><left/><right/><top/><bottom/><diagonal/></border>
    <border>
      <left style="thin"><color rgb="FF333333"/></left>
      <right style="thin"><color rgb="FF333333"/></right>
      <top style="thin"><color rgb="FF333333"/></top>
      <bottom style="thin"><color rgb="FF333333"/></bottom>
    </border>
    <border>
      <left style="thin"><color rgb="FF111111"/></left>
      <right style="thin"><color rgb="FF111111"/></right>
      <top style="medium"><color rgb="FF111111"/></top>
      <bottom style="medium"><color rgb="FF111111"/></bottom>
    </border>
  </borders>
  <cellStyleXfs count="1">
    <xf numFmtId="0" fontId="0" fillId="0" borderId="0"/>
  </cellStyleXfs>
  <cellXfs count="6">
    <xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"><alignment vertical="center"/></xf>
    <xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1" applyAlignment="1"><alignment horizontal="left" vertical="center"/></xf>
    <xf numFmtId="0" fontId="2" fillId="0" borderId="0" xfId="0" applyFont="1" applyAlignment="1"><alignment horizontal="left" vertical="center"/></xf>
    <xf numFmtId="0" fontId="2" fillId="2" borderId="2" xfId="0" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center" wrapText="1"/></xf>
    <xf numFmtId="0" fontId="0" fillId="0" borderId="1" xfId="0" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="left" vertical="center" wrapText="1"/></xf>
    <xf numFmtId="0" fontId="0" fillId="0" borderId="1" xfId="0" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center" wrapText="1"/></xf>
  </cellXfs>
</styleSheet>`

  const contentTypesXml = `<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>
  <Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
  <Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>
</Types>`

  const rootRelsXml = `<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>
</Relationships>`

  const workbookXml = `<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
  <sheets>
    <sheet name="Laporan Kunjungan" sheetId="1" r:id="rId1"/>
  </sheets>
</workbook>`

  const workbookRelsXml = `<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>
  <Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>
</Relationships>`

  return createZipBlob(
    [
      { name: '[Content_Types].xml', content: contentTypesXml },
      { name: '_rels/.rels', content: rootRelsXml },
      { name: 'xl/workbook.xml', content: workbookXml },
      { name: 'xl/_rels/workbook.xml.rels', content: workbookRelsXml },
      { name: 'xl/styles.xml', content: stylesXml },
      { name: 'xl/worksheets/sheet1.xml', content: sheetXml },
    ],
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
  )
}

export const downloadVisitReportExcel = (options) => {
  const blob = buildVisitReportXlsxBlob(options)
  const dateSlug = options?.filters?.rawTanggal || 'laporan'
  const filename = `rekap-kunjungan-kliniku-${dateSlug}.xlsx`
  triggerBlobDownload(blob, filename)
  return filename
}

// =========================================================================
// 2. EXPORT PDF (.pdf) MULTI-HALAMAN A4 LANDSCAPE — LAPORAN FORMAL MONOKROM
// =========================================================================

const FORMAL_FONT = '"Times New Roman", Times, Georgia, serif'

const PDF_COLUMNS = [
  { key: 'no', title: 'No', width: 36, align: 'center' },
  { key: 'tanggalWaktu', title: 'Tanggal / Waktu', width: 92, align: 'center' },
  { key: 'noAntrean', title: 'No. Antrean', width: 78, align: 'center' },
  { key: 'norm', title: 'No. RM', width: 92, align: 'center' },
  { key: 'nik', title: 'NIK', width: 118, align: 'center' },
  { key: 'nama', title: 'Nama Pasien', width: 130, align: 'left' },
  { key: 'usia', title: 'Usia', width: 54, align: 'center' },
  { key: 'jenisKelamin', title: 'Jenis Kelamin', width: 82, align: 'center' },
  { key: 'poli', title: 'Poliklinik', width: 126, align: 'left' },
  { key: 'dokter', title: 'Dokter', width: 130, align: 'left' },
  { key: 'pendaftaran', title: 'Pendaftaran', width: 90, align: 'center' },
  { key: 'status', title: 'Status', width: 88, align: 'center' },
]

const loadImageSafe = (src) =>
  new Promise((resolve) => {
    if (!src || typeof Image === 'undefined') {
      resolve(null)
      return
    }
    const img = new Image()
    img.crossOrigin = 'anonymous'
    img.onload = () => resolve(img)
    img.onerror = () => resolve(null)
    img.src = src
  })

const drawCenteredWrappedLines = (ctx, lines, cellX, cellW, cellY, cellH, lineHeight = 14) => {
  const totalTextH = lines.length * lineHeight
  let textY = cellY + (cellH - totalTextH) / 2 + lineHeight - 3
  lines.forEach((line) => {
    ctx.fillText(line, cellX + cellW / 2, textY)
    textY += lineHeight
  })
}

const drawLeftWrappedLines = (ctx, lines, cellX, cellY, cellH, lineHeight = 14) => {
  const totalTextH = lines.length * lineHeight
  let textY = cellY + (cellH - totalTextH) / 2 + lineHeight - 3
  lines.forEach((line) => {
    ctx.fillText(line, cellX + 8, textY)
    textY += lineHeight
  })
}

export const downloadVisitReportPdf = async ({
  visits = [],
  filters = {},
  summary = {},
  adminName = 'Admin Loket',
  exportedAt = '',
  logoUrl = '',
}) => {
  const pageW = 1188
  const pageH = 840
  const margin = 36
  const contentW = pageW - margin * 2
  const scale = 2
  const footerReserved = 36
  const tableHeaderH = 38

  const measureCanvas = document.createElement('canvas')
  const mCtx = measureCanvas.getContext('2d')
  if (!mCtx) {
    throw new Error('Browser tidak mendukung pembuatan PDF laporan.')
  }

  const logoImg = await loadImageSafe(logoUrl)

  mCtx.font = `400 11px ${FORMAL_FONT}`
  const measuredRows = visits.map((row, idx) => {
    const tanggalWaktuLines = [String(row.tanggal || '-'), String(row.waktu || '-')]
    const noAntreanLines = wrapCanvasLines(mCtx, row.noAntrean || '-', PDF_COLUMNS[2].width - 12)
    const normLines = wrapCanvasLines(mCtx, row.norm || '-', PDF_COLUMNS[3].width - 12)
    const nikLines = wrapCanvasLines(mCtx, row.nik || '-', PDF_COLUMNS[4].width - 12)
    const namaLines = wrapCanvasLines(mCtx, row.nama || '-', PDF_COLUMNS[5].width - 16)
    const usiaLines = wrapCanvasLines(mCtx, row.usia || '-', PDF_COLUMNS[6].width - 10)
    const jkLines = wrapCanvasLines(mCtx, row.jenisKelamin || '-', PDF_COLUMNS[7].width - 10)
    const poliLines = wrapCanvasLines(mCtx, row.poli || '-', PDF_COLUMNS[8].width - 16)
    const dokterLines = wrapCanvasLines(mCtx, row.dokter || '-', PDF_COLUMNS[9].width - 16)
    const pendaftaranLines = wrapCanvasLines(mCtx, row.pendaftaran || '-', PDF_COLUMNS[10].width - 10)
    const statusLines = wrapCanvasLines(mCtx, row.status || '-', PDF_COLUMNS[11].width - 10)

    const maxLines = Math.max(
      tanggalWaktuLines.length,
      noAntreanLines.length,
      normLines.length,
      nikLines.length,
      namaLines.length,
      usiaLines.length,
      jkLines.length,
      poliLines.length,
      dokterLines.length,
      pendaftaranLines.length,
      statusLines.length
    )

    const rowHeight = Math.max(36, maxLines * 14 + 14)

    return {
      no: row.no ?? idx + 1,
      tanggalWaktuLines,
      noAntreanLines,
      normLines,
      nikLines,
      namaLines,
      usiaLines,
      jkLines,
      poliLines,
      dokterLines,
      pendaftaranLines,
      statusLines,
      rowHeight,
    }
  })

  // Bagi baris ke beberapa halaman secara otomatis
  const pagesData = []
  const firstPageTop = margin + 170
  const nextPageTop = margin + 40
  const bottomLimit = pageH - margin - footerReserved

  if (measuredRows.length === 0) {
    pagesData.push([])
  } else {
    let idx = 0
    let pageIndex = 0
    while (idx < measuredRows.length) {
      const startY = (pageIndex === 0 ? firstPageTop : nextPageTop) + tableHeaderH
      let y = startY
      const pageRows = []
      while (idx < measuredRows.length) {
        const item = measuredRows[idx]
        if (pageRows.length > 0 && y + item.rowHeight > bottomLimit) {
          break
        }
        pageRows.push(item)
        y += item.rowHeight
        idx++
      }
      pagesData.push(pageRows)
      pageIndex++
    }
  }

  const totalPages = pagesData.length
  const renderedPages = pagesData.map((pageRows, pageIdx) => {
    const canvas = document.createElement('canvas')
    canvas.width = pageW * scale
    canvas.height = pageH * scale
    const ctx = canvas.getContext('2d')
    if (!ctx) {
      throw new Error('Browser tidak mendukung pembuatan PDF laporan.')
    }
    ctx.scale(scale, scale)

    // Latar putih bersih formal
    ctx.fillStyle = '#FFFFFF'
    ctx.fillRect(0, 0, pageW, pageH)

    let cursorY = margin

    if (pageIdx === 0) {
      // Kop Klinik Formal di kiri atas
      let kopTextX = margin
      if (logoImg) {
        try {
          const logoH = 54
          const logoW = Math.min(72, (logoImg.width / Math.max(1, logoImg.height)) * logoH)
          ctx.drawImage(logoImg, margin, cursorY + 4, logoW, logoH)
          kopTextX = margin + logoW + 16
        } catch (e) {
          kopTextX = margin
        }
      }

      ctx.textAlign = 'left'
      ctx.fillStyle = '#111111'
      ctx.font = `700 15px ${FORMAL_FONT}`
      ctx.fillText('KLINIKU — LAYANAN KESEHATAN TERPADU', kopTextX, cursorY + 18)

      ctx.font = `400 12px ${FORMAL_FONT}`
      ctx.fillText('Unit Administrasi Loket & Rekap Pelayanan Antrean Pasien', kopTextX, cursorY + 37)
      ctx.fillText(
        `Dicetak oleh: ${adminName || 'Admin Loket'}   |   Waktu Ekspor: ${exportedAt || '-'}`,
        kopTextX,
        cursorY + 55
      )

      cursorY += 72

      // Garis pembatas kop formal (garis tebal hitam)
      ctx.strokeStyle = '#111111'
      ctx.lineWidth = 1.6
      ctx.beginPath()
      ctx.moveTo(margin, cursorY)
      ctx.lineTo(margin + contentW, cursorY)
      ctx.stroke()

      cursorY += 26

      // Judul Tengah Laporan Formal
      ctx.textAlign = 'center'
      ctx.fillStyle = '#111111'
      ctx.font = `700 15px ${FORMAL_FONT}`
      ctx.fillText('LAPORAN REKAP DATA KUNJUNGAN PASIEN', pageW / 2, cursorY)

      cursorY += 20
      ctx.font = `700 12px ${FORMAL_FONT}`
      ctx.fillText(`PERIODE: ${String(filters.tanggalLabel || '-').toUpperCase()}`, pageW / 2, cursorY)

      cursorY += 20
      ctx.font = `400 11px ${FORMAL_FONT}`
      const filterLine = `Poliklinik: ${filters.poliLabel || 'Semua Poli'}   |   Status: ${
        filters.statusLabel || 'Semua Status'
      }${filters.searchQuery ? `   |   Kata Kunci: "${filters.searchQuery}"` : ''}`
      ctx.fillText(filterLine, pageW / 2, cursorY)

      cursorY += 18
      ctx.font = `700 11px ${FORMAL_FONT}`
      ctx.fillText(
        `Total Kunjungan: ${summary.total ?? visits.length} Pasien   •   Selesai Diperiksa: ${
          summary.selesai ?? 0
        } Pasien   •   Batal / Dilewati: ${summary.batal ?? 0} Pasien`,
        pageW / 2,
        cursorY
      )

      cursorY += 14
    } else {
      ctx.textAlign = 'left'
      ctx.fillStyle = '#111111'
      ctx.font = `700 12px ${FORMAL_FONT}`
      ctx.fillText('KLINIKU — LAPORAN REKAP DATA KUNJUNGAN PASIEN (Lanjutan)', margin, cursorY + 18)

      ctx.textAlign = 'right'
      ctx.font = `400 11px ${FORMAL_FONT}`
      ctx.fillText(`Periode: ${filters.tanggalLabel || '-'}`, margin + contentW, cursorY + 18)

      cursorY += 32
    }

    // Header Tabel Formal dengan Border Penuh
    ctx.fillStyle = '#F3F4F6'
    ctx.fillRect(margin, cursorY, contentW, tableHeaderH)
    ctx.strokeStyle = '#222222'
    ctx.lineWidth = 1.2
    ctx.strokeRect(margin, cursorY, contentW, tableHeaderH)

    let colX = margin
    PDF_COLUMNS.forEach((col, cIdx) => {
      if (cIdx > 0) {
        ctx.beginPath()
        ctx.moveTo(colX, cursorY)
        ctx.lineTo(colX, cursorY + tableHeaderH)
        ctx.stroke()
      }

      ctx.fillStyle = '#111111'
      ctx.font = `700 11px ${FORMAL_FONT}`
      ctx.textAlign = 'center'
      const titleLines = wrapCanvasLines(ctx, col.title, col.width - 8)
      drawCenteredWrappedLines(ctx, titleLines, colX, col.width, cursorY, tableHeaderH, 13)
      colX += col.width
    })

    cursorY += tableHeaderH

    // Isi Tabel dengan Border Grid Penuh Hitam-Putih
    if (pageRows.length === 0) {
      ctx.strokeStyle = '#222222'
      ctx.lineWidth = 1
      ctx.strokeRect(margin, cursorY, contentW, 48)
      ctx.textAlign = 'center'
      ctx.fillStyle = '#333333'
      ctx.font = `400 12px ${FORMAL_FONT}`
      ctx.fillText(
        'Tidak ada data kunjungan pasien untuk filter atau pencarian yang dipilih.',
        pageW / 2,
        cursorY + 29
      )
    } else {
      pageRows.forEach((item) => {
        const rh = item.rowHeight
        ctx.strokeStyle = '#333333'
        ctx.lineWidth = 0.9
        ctx.strokeRect(margin, cursorY, contentW, rh)

        const cellData = [
          { lines: [String(item.no)], align: 'center' },
          { lines: item.tanggalWaktuLines, align: 'center' },
          { lines: item.noAntreanLines, align: 'center' },
          { lines: item.normLines, align: 'center' },
          { lines: item.nikLines, align: 'center' },
          { lines: item.namaLines, align: 'left' },
          { lines: item.usiaLines, align: 'center' },
          { lines: item.jkLines, align: 'center' },
          { lines: item.poliLines, align: 'left' },
          { lines: item.dokterLines, align: 'left' },
          { lines: item.pendaftaranLines, align: 'center' },
          { lines: item.statusLines, align: 'center' },
        ]

        let x = margin
        PDF_COLUMNS.forEach((col, cIdx) => {
          if (cIdx > 0) {
            ctx.beginPath()
            ctx.moveTo(x, cursorY)
            ctx.lineTo(x, cursorY + rh)
            ctx.stroke()
          }

          ctx.fillStyle = '#111111'
          ctx.font = `400 11px ${FORMAL_FONT}`
          if (cellData[cIdx].align === 'center') {
            ctx.textAlign = 'center'
            drawCenteredWrappedLines(ctx, cellData[cIdx].lines, x, col.width, cursorY, rh, 14)
          } else {
            ctx.textAlign = 'left'
            drawLeftWrappedLines(ctx, cellData[cIdx].lines, x, cursorY, rh, 14)
          }

          x += col.width
        })

        cursorY += rh
      })
    }

    // Footer halaman formal
    const footerY = pageH - margin - 8
    ctx.strokeStyle = '#999999'
    ctx.lineWidth = 0.8
    ctx.beginPath()
    ctx.moveTo(margin, footerY - 14)
    ctx.lineTo(margin + contentW, footerY - 14)
    ctx.stroke()

    ctx.textAlign = 'left'
    ctx.fillStyle = '#333333'
    ctx.font = `400 10px ${FORMAL_FONT}`
    ctx.fillText('Laporan Resmi Portal Admin KLINIKU', margin, footerY)

    ctx.textAlign = 'right'
    ctx.fillText(`Halaman ${pageIdx + 1} dari ${totalPages}`, margin + contentW, footerY)

    const dataUrl = canvas.toDataURL('image/jpeg', 0.94)
    const jpegBytes = base64ToUint8Array(dataUrl.split(',')[1])
    return { jpegBytes, width: canvas.width, height: canvas.height }
  })

  const pdfBlob = buildMultiPageJpegPdfBlob(renderedPages, {
    pageWidth: 841.89,
    pageHeight: 595.28,
    margin: 18,
  })
  const dateSlug = filters?.rawTanggal || 'laporan'
  const filename = `rekap-kunjungan-kliniku-${dateSlug}.pdf`
  triggerBlobDownload(pdfBlob, filename)
  return filename
}
