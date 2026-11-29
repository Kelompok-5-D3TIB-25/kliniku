<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Dokter;
use App\Models\Poli;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Validator;

class AdminDokterController extends Controller
{
    /**
     * Menampilkan daftar dokter yang terdaftar (US-06).
     */
    public function index(Request $request): JsonResponse
    {
        $query = Dokter::with(['user', 'poli']);

        if ($request->filled('poli_id')) {
            $query->where('dokter_poli_id', $request->poli_id);
        }

        $dokters = $query->orderBy('dokter_user_id', 'asc')->get()->map(function ($d) {
            return [
                'dokter_user_id' => $d->dokter_user_id,
                'nip' => $d->dokter_nip,
                'nama' => $d->user->user_nama ?? null,
                'nik' => $d->user->user_nik ?? null,
                'nowa' => $d->user->user_nowa ?? null,
                'email' => $d->user->user_email ?? null,
                'sip' => $d->dokter_sip,
                'spesialisasi' => $d->dokter_spesialisasi,
                'kuota_harian' => $d->dokter_kuotaharian,
                'status' => $d->user->user_status ?? 'aktif',
                'poli' => [
                    'poli_id' => $d->poli->poli_id ?? null,
                    'poli_nama' => $d->poli->poli_nama ?? null,
                ],
            ];
        });

        return response()->json([
            'status' => 'success',
            'data' => $dokters,
        ], 200);
    }

    /**
     * Mendaftarkan akun dokter baru oleh Admin Loket (US-06).
     */
    public function store(Request $request): JsonResponse
    {
        $input = $request->all();

        // Normalisasi alias poli: poli_id / dokter_poli_id / poli (nama atau id)
        if (empty($input['poli_id'])) {
            if (!empty($input['dokter_poli_id'])) {
                $input['poli_id'] = $input['dokter_poli_id'];
            } elseif (!empty($input['poli'])) {
                if (is_numeric($input['poli'])) {
                    $input['poli_id'] = (int) $input['poli'];
                } else {
                    $matchedPoli = Poli::where('poli_nama', 'LIKE', '%' . trim((string) $input['poli']) . '%')->first();
                    if ($matchedPoli) {
                        $input['poli_id'] = $matchedPoli->poli_id;
                    }
                }
            }
        }

        $validator = Validator::make($input, [
            'nama' => 'required|string|max:150',
            'poli_id' => 'required|integer|exists:poli,poli_id',
            'sip' => 'required|string|max:50|unique:dokter,dokter_sip',
            'nip' => 'nullable|string|max:30|unique:dokter,dokter_nip',
            'nik' => 'nullable|digits:16|unique:user,user_nik',
            'nowa' => 'nullable|string|min:9|max:15',
            'email' => 'nullable|email|max:100|unique:user,user_email',
            'spesialisasi' => 'nullable|string|max:100',
            'kuota_harian' => 'nullable|integer|min:1|max:200',
            'password' => 'nullable|string|min:8',
        ], [
            'nama.required' => 'Nama lengkap dokter wajib diisi.',
            'poli_id.required' => 'Poliklinik tujuan wajib dipilih.',
            'poli_id.exists' => 'Poliklinik yang dipilih tidak valid.',
            'sip.required' => 'Nomor SIP dokter wajib diisi.',
            'sip.unique' => 'Nomor SIP dokter sudah terdaftar.',
            'nip.unique' => 'NIP dokter sudah terdaftar.',
            'nik.digits' => 'NIK dokter harus terdiri dari tepat 16 digit angka.',
            'nik.unique' => 'NIK dokter sudah terdaftar di sistem.',
            'email.unique' => 'Alamat email sudah digunakan oleh akun lain.',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => 'Validasi gagal.',
                'errors' => $validator->errors(),
            ], 422);
        }

        try {
            $dokter = DB::transaction(function () use ($input) {
                // Generate atomic sequential USR-DOC-XXX
                $latestUser = User::where('user_id', 'LIKE', 'USR-DOC-%')
                    ->orderByRaw('CAST(SUBSTRING(user_id, 9) AS UNSIGNED) DESC')
                    ->lockForUpdate()
                    ->first();

                $nextSeq = $latestUser ? (((int) substr($latestUser->user_id, 8)) + 1) : 1;
                $dokterUserId = sprintf('USR-DOC-%03d', $nextSeq);

                // Resolve unique 16-digit NIK if omitted
                $nik = $input['nik'] ?? null;
                if (empty($nik) && !empty($input['nip'])) {
                    $nipDigits = preg_replace('/[^0-9]/', '', (string) $input['nip']);
                    if (strlen($nipDigits) >= 16) {
                        $candidate = substr($nipDigits, 0, 16);
                        if (!User::where('user_nik', $candidate)->exists()) {
                            $nik = $candidate;
                        }
                    }
                }
                if (empty($nik)) {
                    do {
                        $nik = '99' . sprintf('%04d', $nextSeq) . str_pad((string) random_int(1000000000, 9999999999), 10, '0', STR_PAD_LEFT);
                    } while (User::where('user_nik', $nik)->exists());
                }

                // Normalize WhatsApp phone
                $nowa = '080000000000';
                if (!empty($input['nowa'])) {
                    $nowa = preg_replace('/[^0-9]/', '', (string) $input['nowa']);
                    if (str_starts_with($nowa, '62')) {
                        $nowa = '0' . substr($nowa, 2);
                    }
                }

                $poli = Poli::findOrFail($input['poli_id']);

                User::create([
                    'user_id' => $dokterUserId,
                    'user_role' => 'dokter',
                    'user_nama' => trim((string) $input['nama']),
                    'user_nik' => $nik,
                    'user_nowa' => $nowa,
                    'user_email' => !empty($input['email']) ? trim((string) $input['email']) : null,
                    'user_password' => Hash::make($input['password'] ?? 'Dokter123!'),
                    'user_status' => 'aktif',
                ]);

                return Dokter::create([
                    'dokter_user_id' => $dokterUserId,
                    'dokter_nip' => !empty($input['nip']) ? trim((string) $input['nip']) : null,
                    'dokter_role' => 'dokter',
                    'dokter_spesialisasi' => !empty($input['spesialisasi'])
                        ? trim((string) $input['spesialisasi'])
                        : $poli->poli_nama,
                    'dokter_sip' => trim((string) $input['sip']),
                    'dokter_kuotaharian' => $input['kuota_harian'] ?? 25,
                    'dokter_poli_id' => $poli->poli_id,
                ]);
            });

            $dokter->load(['user', 'poli']);

            return response()->json([
                'status' => 'success',
                'message' => "Akun dokter {$dokter->user->user_nama} berhasil ditambahkan.",
                'data' => [
                    'dokter_user_id' => $dokter->dokter_user_id,
                    'nip' => $dokter->dokter_nip,
                    'nik' => $dokter->user->user_nik,
                    'nama' => $dokter->user->user_nama,
                    'nowa' => $dokter->user->user_nowa,
                    'email' => $dokter->user->user_email,
                    'sip' => $dokter->dokter_sip,
                    'spesialisasi' => $dokter->dokter_spesialisasi,
                    'kuota_harian' => $dokter->dokter_kuotaharian,
                    'poli' => [
                        'poli_id' => $dokter->poli->poli_id,
                        'poli_nama' => $dokter->poli->poli_nama,
                    ],
                ],
            ], 201);
        } catch (\Throwable $e) {
            Log::error('Error membuat akun dokter baru: ' . $e->getMessage());
            return response()->json([
                'status' => 'error',
                'message' => 'Terjadi kesalahan sistem saat menambahkan akun dokter: ' . $e->getMessage(),
            ], 500);
        }
    }
}
