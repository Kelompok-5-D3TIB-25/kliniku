# Panduan Teknis Pencegahan SQL Injection (SQLi) — KLINIKU

> **Ringkas**: seluruh akses database memakai Eloquent/query builder dengan parameter binding, sehingga input pengguna tidak pernah menjadi bagian dari struktur SQL. Di `backend/app/` tidak ada `DB::raw`, `whereRaw`, `selectRaw`, `DB::select`, maupun `DB::statement`. Nomor baris mengacu pada revisi kode saat dokumen ini ditulis.

---

## 1. Ringkasan

| Aspek | Implementasi di KLINIKU |
| :--- | :--- |
| Mekanisme utama | PDO prepared statements via Eloquent/query builder |
| Raw SQL berinterpolasi | Tidak ada di `backend/app/` |
| Lapisan tambahan | Validasi regex `LoginRequest`, `RegisterPatientRequest` |
| Endpoint utama | `/login`, `/check-nik`, `/register`, dan seluruh endpoint ber-`jwt.auth` |
| Bukti ketahanan | 3 test SQLi di `SecurityFeaturesTest` |

---

## 2. Arsitektur & Cara Kerja Prepared Statements

Query dikirim ke MySQL dalam dua bagian terpisah:

```text
Template SQL : SELECT * FROM user WHERE user_nik = ?   <-- struktur dikunci
Parameter    : ['3372020912254658']                    <-- selalu diperlakukan sebagai data
```

Karena struktur query sudah ditetapkan sebelum data dikirim, karakter seperti `'`, `;`, `--`, atau `#` tidak dapat mengubah logika SQL. Eloquent menghasilkan pola ini otomatis untuk `where()`, `find()`, `create()`, `update()`, dan `delete()`.

---

## 3. Berkas dan Potongan Kode Terkait

### 3.1 Lookup User saat Login

**File**: `backend/app/Http/Controllers/Api/LoginController.php` — baris 67-69 (email) dan 88-90 (NIK), method `login()`

```php
$user = User::with(['pasien.poli', 'dokter.poli', 'staf'])
    ->where('user_nik', $loginNik)
    ->first();
```

**Apa yang dilakukan**: menghasilkan `SELECT ... WHERE user_nik = ? LIMIT 1`; `$loginNik` diikat sebagai parameter. Hal yang sama berlaku untuk `where('user_email', $loginEmail)` di baris 68.

### 3.2 Insert Data Pasien

**File**: `backend/app/Http/Controllers/Api/RegisterController.php` — baris 66-75, method `register()`

```php
$user = User::create([
    'user_id' => $userId,
    'user_role' => 'pasien',
    'user_nama' => trim($validated['nama']),
    'user_nik' => $validated['nik'],
    'user_nowa' => $nowa,
    'user_email' => strtolower(trim($validated['email'])),
    'user_password' => Hash::make($validated['password']),
    'user_status' => 'aktif',
]);
```

**Apa yang dilakukan**: `INSERT INTO user (...) VALUES (?, ?, ...)`; semua nilai termasuk `nama` dan `email` di-bind. Teks yang berisi perintah SQL tetap tersimpan sebagai teks biasa.

### 3.3 Pengecekan NIK

**File**: `backend/app/Http/Controllers/Api/RegisterController.php` — baris 157-159, method `checkNik()`

```php
$isDuplicate = User::where('user_nik', $nik)->exists();

if ($isDuplicate) {
```

**Apa yang dilakukan**: `SELECT EXISTS(... WHERE user_nik = ?)` dengan binding; payload injeksi tidak dieksekusi.

### 3.4 Validasi sebagai Lapisan Tambahan

**File**: `backend/app/Http/Requests/LoginRequest.php` — baris 63-84

```php
return [
    'nik' => [
        'nullable',
        'required_without:email',
        'string',
        'regex:/^[0-9]{16}$/',
    ],
    'email' => [
        'nullable',
        'required_without:nik',
        'string',
        'email',
    ],
    'password' => [
        'required',
        'string',
    ],
    'recaptcha_token' => [
        'required',
        'string',
    ],
];
```

**File**: `backend/app/Http/Requests/RegisterPatientRequest.php` — baris 26-58

```php
return [
    'nik' => [
        'required',
        'string',
        'regex:/^[0-9]{16}$/',
        'unique:user,user_nik',
    ],
    'nama' => [
        'required',
        'string',
        'min:2',
        'max:150',
    ],
    'email' => [
        'required',
        'string',
        'email',
        'max:100',
        'unique:user,user_email',
    ],
    'nowa' => [
        'required',
        'string',
        'min:10',
        'max:15',
        'regex:/^(\+62|62|0)[0-9]{8,13}$/',
    ],
    'password' => [
        'required',
        'string',
        'min:6',
        'max:100',
    ],
```

**Apa yang dilakukan**: NIK dipaksa 16 digit angka, email harus format email, nomor WA dibatasi regex. Payload injeksi pada field tersebut ditolak `422` sebelum query berjalan.

---

## 4. Rute API dan Uji Ketahanan Serangan

| Payload | Endpoint | Hasil |
| :--- | :--- | :--- |
| `nik: "' OR '1'='1"` | `POST /api/login` | `422` — ditolak regex 16 digit. Kalaupun lolos, Eloquent mencari NIK literal tersebut dan tidak menemukan user. |
| `nik: "'; DROP TABLE pasien; --"` | `POST /api/check-nik` | `422` — ditolak regex; tabel `pasien` tetap utuh. |
| `nama: "Budi Hartono'; DROP TABLE user; --"` | `POST /api/register` | `201` — nama tersimpan harfiah; tabel `user` tetap utuh. |

Contoh respons login dengan payload injeksi:

```json
{
  "success": false,
  "message": "Format input data login tidak valid. Silakan periksa kembali NIK/email, password, dan centang reCAPTCHA.",
  "errors": {
    "nik": ["NIK harus berupa 16 digit angka sesuai KTP."]
  }
}
```

---

## 5. Pengujian Otomatis

```bash
docker compose exec app php artisan test --filter=SecurityFeaturesTest
```

| Test | Yang diverifikasi |
| :--- | :--- |
| `test_login_resists_sql_injection_payloads` | 6 payload injeksi dijawab `401`/`422` (bukan `500`), tabel `user` tetap utuh. |
| `test_check_nik_resists_sql_injection_payloads` | 3 payload dijawab `422`, tabel `pasien` tetap utuh. |
| `test_registration_resists_sql_injection_in_text_fields` | Payload nama tersimpan literal, tabel `user` tidak terhapus. |

Potongan test `check-nik` (`backend/tests/Feature/SecurityFeaturesTest.php` baris 283-305):

```php
public function test_check_nik_resists_sql_injection_payloads(): void
{
    $payloads = [
        "' OR '1'='1",
        "3372020912254658' OR 1=1 --",
        "'; DROP TABLE pasien; --",
    ];

    foreach ($payloads as $payload) {
        $response = $this->postJson('/api/v1/check-nik', [
            'nik' => $payload,
        ]);

        $response->assertStatus(422);
        $response->assertJson([
            'success' => false,
            'available' => false,
        ]);
    }

    // Assert pasien table still exists and data remains intact
    $this->assertGreaterThan(0, Pasien::count());
}
```

---

## 6. Checklist & Standar Pengembang

1. Jangan menyisipkan variabel ke string SQL. Gunakan binding:
   ```php
   DB::select('SELECT * FROM user WHERE user_nik = ?', [$nik]);
   ```
2. Utamakan method Eloquent (`where`, `find`, `create`, `update`).
3. Jika terpaksa raw query, selalu pakai placeholder:
   ```php
   User::whereRaw('user_nama = ?', [$nama]);   // benar
   User::whereRaw("user_nama = '$nama'");       // dilarang
   ```
4. Batasi hak akun database produksi ke kebutuhan aplikasi (tanpa hak administratif).
