<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\SimpanDokumenMitraRequest;
use App\Models\Mitra;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Schema;

class MitraRegisterController extends Controller
{
    private function formatToLocal($phone)
    {
        $phone = preg_replace('/[^0-9]/', '', $phone);

        if (str_starts_with($phone, '62')) {
            return '0' . substr($phone, 2);
        }
        if (str_starts_with($phone, '8')) {
            return '0' . $phone;
        }
        return $phone;
    }

    private function formatToInternational($phone)
    {
        $phone = preg_replace('/[^0-9]/', '', $phone);

        if (str_starts_with($phone, '0')) {
            return '62' . substr($phone, 1);
        }
        if (!str_starts_with($phone, '62')) {
            return '62' . $phone;
        }
        return $phone;
    }

    public function registerPhone(Request $request)
    {
        $request->validate(['phone' => 'required|string']);

        $raw = trim((string) $request->phone);
        $dbPhone = $this->formatToLocal($raw);
        $fonntePhone = $this->formatToInternational($raw);

        if (! preg_match('/^628[1-9][0-9]{7,11}$/', $fonntePhone)) {
            return response()->json([
                'success' => false,
                'message' => 'Format nomor WhatsApp tidak valid.',
            ], 422);
        }

        // Nomor yang sudah terdaftar sebagai pelanggan tidak boleh dipakai daftar mitra
        $sudahPelanggan = User::where(function ($q) use ($raw, $dbPhone, $fonntePhone) {
            $q->where('no_hp', $raw)
                ->orWhere('no_hp', $dbPhone)
                ->orWhere('no_hp', $fonntePhone);
        })->whereNotNull('no_hp_verified_at')->exists();

        if ($sudahPelanggan) {
            return response()->json([
                'success' => false,
                'message' => 'Nomor HP ini sudah terdaftar sebagai akun pelanggan. Gunakan nomor lain untuk akun mitra.',
            ], 422);
        }

        $mitraAda = Mitra::where(function ($q) use ($raw, $dbPhone, $fonntePhone) {
            $q->where('no_whatsapp', $raw)
                ->orWhere('no_whatsapp', $dbPhone)
                ->orWhere('no_whatsapp', $fonntePhone);
        })->first();

        if ($mitraAda) {
            $statusSekarang = strtolower(trim((string) $mitraAda->status_verifikasi));

            // Hanya akun yang sudah disetujui admin yang ditolak sebagai "sudah terdaftar".
            if (in_array($statusSekarang, ['disetujui', 'approved'], true)) {
                return response()->json([
                    'success' => false,
                    'message' => 'Nomor WhatsApp ini sudah terdaftar sebagai akun mitra. Silakan masuk di halaman Masuk.',
                ], 422);
            }

            // Jika mitra sudah mengirim dokumen (menunggu verifikasi admin atau ditolak),
            // arahkan langsung ke layar Menunggu Verifikasi tanpa notifikasi error.
            $dokumenLengkap = ! empty($mitraAda->foto_ktp)
                && ! empty($mitraAda->foto_npwp)
                && ! empty($mitraAda->sertifikat_halal);

            if (in_array($statusSekarang, ['menunggu_verifikasi', 'ditolak'], true) || $dokumenLengkap) {
                if ($statusSekarang !== 'ditolak' && $mitraAda->status_verifikasi !== 'menunggu_verifikasi') {
                    $mitraAda->forceFill(['status_verifikasi' => 'menunggu_verifikasi'])->save();
                }

                return response()->json([
                    'success' => true,
                    'action'  => 'menunggu_verifikasi',
                    'status'  => $statusSekarang === 'ditolak' ? 'ditolak' : 'menunggu_verifikasi',
                    'phone'   => $mitraAda->no_whatsapp ?: $dbPhone,
                    'message' => 'Pendaftaran mitra sedang menunggu verifikasi admin.',
                ], 200);
            }
        }

        $otp = sprintf("%06d", random_int(0, 999999));

        Mitra::updateOrCreate(
            ['no_whatsapp' => $dbPhone],
            ['otp' => $otp, 'status_verifikasi' => 'pending']
        );

        try {
            $res = Http::withHeaders(['Authorization' => config('services.fonnte.token')])
                ->asForm()->timeout(15)
                ->post('https://api.fonnte.com/send', [
                    'target'  => $fonntePhone,
                    'message' => "Kode verifikasi LastBite Anda adalah: *{$otp}*.\n\nJangan berikan kode ini kepada siapa pun.",
                ]);

            $body = $res->json();

            if (! $res->successful() || ($body['status'] ?? false) !== true) {
                Log::warning('Fonnte gagal kirim OTP mitra', [
                    'phone' => $fonntePhone,
                    'http' => $res->status(),
                    'response' => $body ?? $res->body(),
                ]);
                $alasan = is_array($body) ? ($body['reason'] ?? json_encode($body)) : 'HTTP ' . $res->status();
                return response()->json([
                    'success' => false,
                    'message' => config('app.debug') ? "Gagal kirim WhatsApp: {$alasan}" : 'Gagal kirim WhatsApp',
                ], 502);
            }

            return response()->json(['success' => true, 'message' => 'OTP terkirim']);
        } catch (\Throwable $e) {
            Log::error('Fonnte error: ' . $e->getMessage());
            return response()->json(['success' => false, 'message' => 'Gagal kirim WhatsApp'], 500);
        }
    }

    public function verifyOtp(Request $request)
    {
        $request->validate([
            'phone' => 'required|string',
            'otp' => 'required|string',
        ]);

        $dbPhone = $this->formatToLocal($request->phone);

        $mitra = Mitra::where('no_whatsapp', $dbPhone)
            ->where('otp', $request->otp)
            ->first();

        if (!$mitra) {
            return response()->json([
                'success' => false,
                'message' => 'Kode OTP salah atau tidak valid!'
            ], 400);
        }

        $mitra->forceFill([
            'status_verifikasi' => 'verified',
            'otp' => null,
        ])->save();

        return response()->json([
            'success' => true,
            'message' => 'OTP berhasil diverifikasi!',
            'data' => $mitra
        ], 200);
    }

    public function setPassword(Request $request)
    {
        Log::info('Data set-password diterima:', $request->except('password'));

        $request->validate([
            'phone' => 'required|string',
            'password' => 'required|string|min:8',
        ]);

        $dbPhone = $this->formatToLocal($request->phone);

        $mitra = Mitra::where('no_whatsapp', $dbPhone)->first();

        if (!$mitra) {
            Log::warning('Mitra tidak ditemukan untuk nomor: ' . $dbPhone);
            return response()->json([
                'success' => false,
                'message' => 'Data mitra tidak ditemukan. Silakan ulangi proses dari awal.'
            ], 404);
        }

        // forceFill + save: tetap tersimpan walau kolom belum ada di $fillable
        $mitra->forceFill([
            'password' => bcrypt($request->password),
        ])->save();

        return response()->json([
            'success' => true,
            'message' => 'Kata sandi berhasil disimpan!',
        ], 200);
    }

    public function setBusinessCategory(Request $request)
    {
        Log::info('Data kategori usaha diterima:', $request->all());

        $request->validate([
            'phone' => 'required|string',
            'kategori_usaha' => 'required|string',
        ]);

        $cleanPhone = $this->formatToLocal($request->phone);
        $mitra = Mitra::where('no_whatsapp', $cleanPhone)->first();

        if (!$mitra) {
            return response()->json([
                'success' => false,
                'message' => 'Data mitra tidak ditemukan.'
            ], 404);
        }

        // Jangan timpa nama_usaha dengan kategori. Simpan hanya jika kolom kategori_usaha ada.
        if (Schema::hasColumn($mitra->getTable(), 'kategori_usaha')) {
            $mitra->forceFill([
                'kategori_usaha' => $request->kategori_usaha,
            ])->save();
        }

        return response()->json([
            'success' => true,
            'message' => 'Kategori usaha berhasil disimpan!',
        ], 200);
    }

    public function setAddress(Request $request)
    {
        Log::info('Data alamat & usaha diterima:', $request->all());

        $request->validate([
            'phone' => 'required|string',
            'nama_usaha' => 'required|string',
            'alamat' => 'required|string',
            'latitude' => 'nullable|numeric|between:-90,90',
            'longitude' => 'nullable|numeric|between:-180,180',
        ]);

        $cleanPhone = $this->formatToLocal($request->phone);
        $mitra = Mitra::where('no_whatsapp', $cleanPhone)->first();

        if (!$mitra) {
            return response()->json([
                'success' => false,
                'message' => 'Data mitra tidak ditemukan.'
            ], 404);
        }

        $updateData = [
            'nama_usaha' => $request->nama_usaha,
            'alamat' => $request->alamat,
        ];
        if ($request->filled('latitude') && $request->filled('longitude')) {
            if (Schema::hasColumn($mitra->getTable(), 'latitude')) {
                $updateData['latitude'] = (float) $request->latitude;
            }
            if (Schema::hasColumn($mitra->getTable(), 'longitude')) {
                $updateData['longitude'] = (float) $request->longitude;
            }
            if (Schema::hasColumn($mitra->getTable(), 'lokasi_diperbarui_pada')) {
                $updateData['lokasi_diperbarui_pada'] = now();
            }
        }

        $mitra->forceFill($updateData)->save();

        return response()->json([
            'success' => true,
            'message' => 'Nama usaha dan alamat berhasil disimpan!',
        ], 200);
    }

    public function setDocuments(SimpanDokumenMitraRequest $request)
    {
        Log::info('Data set-documents diterima:', [
            'phone' => $request->phone,
            'has_foto_ktp' => $request->hasFile('foto_ktp'),
            'has_foto_npwp' => $request->hasFile('foto_npwp'),
            'has_sertifikat_halal' => $request->hasFile('sertifikat_halal'),
            'files' => array_keys($request->allFiles()),
        ]);

        $request->validated();

        $cleanPhone = $this->formatToLocal($request->phone);
        $mitra = Mitra::where('no_whatsapp', $cleanPhone)
            ->orWhere('no_whatsapp', $request->phone)
            ->orWhere('no_whatsapp', $this->formatToInternational($request->phone))
            ->first();

        if (!$mitra) {
            Log::warning('Data mitra tidak ditemukan untuk nomor:', [
                'phone' => $request->phone,
                'cleanPhone' => $cleanPhone,
            ]);
            return response()->json(['success' => false, 'message' => 'Data mitra tidak ditemukan.'], 404);
        }

        try {
            $folders = ['foto_ktp' => 'ktp', 'foto_npwp' => 'npwp', 'sertifikat_halal' => 'halal'];
            $data = [
                'status_verifikasi' => 'menunggu_verifikasi',
                'updated_at' => now(),
            ];
            foreach ($folders as $field => $folder) {
                if ($request->hasFile($field)) {
                    $data[$field] = $request->file($field)->store('documents/' . $folder, 'public');
                }
            }

            $mitra->forceFill($data)->save();

            Log::info('Dokumen mitra berhasil disimpan untuk ID: ' . $mitra->id_mitra);
            return response()->json(['success' => true, 'message' => 'Dokumen berhasil diunggah!'], 200);
        } catch (\Throwable $e) {
            Log::error('Error saat menyimpan dokumen mitra: ' . $e->getMessage(), [
                'trace' => $e->getTraceAsString(),
            ]);
            return response()->json([
                'success' => false,
                'message' => 'Gagal menyimpan dokumen di server: ' . $e->getMessage(),
            ], 500);
        }
    }
}
