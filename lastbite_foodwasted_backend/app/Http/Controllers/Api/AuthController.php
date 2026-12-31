<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Mitra;
use App\Models\User;
use App\Services\ModerasiService;
use App\Services\OtpService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;
use Illuminate\Validation\ValidationException;
use RuntimeException;

class AuthController extends Controller
{
    public function register(Request $r)
    {
        $r->merge(['phone' => $this->normalizePhone($r->input('phone') ?? $r->input('no_hp'))]);

        $data = $r->validate([
            'name'          => 'required|string|max:255',
            'nama_pengguna' => ['required', 'string', 'min:3', 'max:8', 'regex:/^[A-Za-z0-9_]+$/'],
            'phone'         => 'required|string',
            'email'         => 'nullable|email|unique:users,email',
            'password'      => 'required|string|min:8|max:72',
        ], [
            'nama_pengguna.required' => 'Nama pengguna wajib diisi.',
            'nama_pengguna.min'      => 'Nama pengguna minimal 3 karakter.',
            'nama_pengguna.max'      => 'Nama pengguna maksimal 8 karakter.',
            'nama_pengguna.regex'    => 'Nama pengguna hanya boleh huruf, angka, dan garis bawah (_).',
            'phone.required'         => 'Nomor HP tidak valid.',
        ]);

        $namaPengguna = strtolower(trim($data['nama_pengguna']));
        if (User::whereRaw('LOWER(nama_pengguna) = ?', [$namaPengguna])->exists()) {
            throw ValidationException::withMessages(['nama_pengguna' => ['Nama pengguna sudah dipakai akun lain.']]);
        }

        if ($this->sudahTerdaftarSebagaiMitra($data['phone'])) {
            throw ValidationException::withMessages(['phone' => ['Nomor HP ini sudah terdaftar sebagai akun mitra. Gunakan nomor lain untuk pelanggan.']]);
        }

        if (User::where('no_hp', $data['phone'])->exists()) {
            throw ValidationException::withMessages(['phone' => ['Nomor HP ini sudah terdaftar.']]);
        }

        $user = User::create([
            'name'          => $data['name'],
            'nama_pengguna' => $namaPengguna,
            'email'         => $data['email'] ?? null,
            'password'      => Hash::make($data['password']),
            'no_hp'         => $data['phone'],
        ]);

        return response()->json([
            'user'  => $user,
            'token' => $user->createToken('flutter')->plainTextToken,
        ], 201);
    }

    /**
     * POST /api/login
     * Mendukung login Pelanggan dengan Nama Pengguna (maks. 8 karakter) ATAU Nomor HP + Password.
     */
    public function login(Request $r)
    {
        $identifier = $r->input('identifier') ?? $r->input('email');

        $r->merge(['identifier' => $identifier]);

        $data = $r->validate([
            'identifier' => 'required|string',
            'password'   => 'required|string',
        ], [
            'identifier.required' => 'Nama pengguna atau Nomor HP wajib diisi.',
            'password.required'   => 'Kata sandi wajib diisi.',
        ]);

        $val = trim($data['identifier']);
        $valLower = strtolower($val);
        $normalizedPhone = $this->normalizePhone($val);
        $localPhone = $normalizedPhone ? ('0' . substr($normalizedPhone, 2)) : null;

        $user = User::whereRaw('LOWER(nama_pengguna) = ?', [$valLower])
            ->orWhere('no_hp', $val)
            ->when($normalizedPhone, function ($query) use ($normalizedPhone, $localPhone) {
                return $query->orWhere('no_hp', $normalizedPhone)
                    ->orWhere('no_hp', $localPhone);
            })
            ->first();

        if (! $user || ! Hash::check($data['password'], $user->password)) {
            throw ValidationException::withMessages([
                'identifier' => ['Nama pengguna/nomor HP atau kata sandi salah.'],
            ]);
        }

        return response()->json([
            'user'  => $user,
            'token' => $user->createToken('flutter')->plainTextToken,
        ]);
    }

    public function me(Request $r)
    {
        ModerasiService::prosesPesananKedaluwarsaDenganJeda();
        return ModerasiService::sinkronkanStatusPelanggan($r->user()->fresh());
    }

    public function logout(Request $r)
    {
        $r->user()->currentAccessToken()->delete();
        return response()->json(['message' => 'Berhasil keluar']);
    }

    // =====================================================================
    //  DAFTAR & MASUK VIA WHATSAPP OTP (Fonnte)
    //  Login email/no_hp + sandi tetap memakai login() di atas.
    // =====================================================================

    /** POST /api/auth/register-phone : validasi lalu kirim OTP. Akun baru dibuat SETELAH OTP benar. */
    public function registerPhone(Request $r, OtpService $otp)
    {
        $r->merge(['phone' => $this->normalizePhone($r->input('phone'))]);

        $data = $r->validate([
            'name'          => 'required|string|min:3|max:100',
            'nama_pengguna' => ['required', 'string', 'min:3', 'max:8', 'regex:/^[A-Za-z0-9_]+$/'],
            'phone'         => 'required|string',
            'password'      => 'required|string|min:8|max:72',
        ], [
            'nama_pengguna.required' => 'Nama pengguna wajib diisi.',
            'nama_pengguna.min'      => 'Nama pengguna minimal 3 karakter.',
            'nama_pengguna.max'      => 'Nama pengguna maksimal 8 karakter.',
            'nama_pengguna.regex'    => 'Nama pengguna hanya boleh huruf, angka, dan garis bawah (_).',
            'phone.required'         => 'Nomor WhatsApp tidak valid.',
            'password.required'      => 'Kata sandi wajib diisi.',
            'password.min'           => 'Kata sandi minimal 8 karakter.',
        ]);

        $namaPengguna = strtolower(trim($data['nama_pengguna']));

        if (User::whereRaw('LOWER(nama_pengguna) = ?', [$namaPengguna])->exists()) {
            throw ValidationException::withMessages(['nama_pengguna' => ['Nama pengguna sudah dipakai akun lain.']]);
        }

        if ($this->sudahTerdaftarSebagaiMitra($data['phone'])) {
            throw ValidationException::withMessages([
                'phone' => ['Nomor HP ini sudah terdaftar sebagai akun mitra. Gunakan nomor lain untuk daftar pelanggan.'],
            ]);
        }

        if (User::where('no_hp', $data['phone'])->whereNotNull('no_hp_verified_at')->exists()) {
            throw ValidationException::withMessages(['phone' => ['Nomor ini sudah terdaftar. Silakan masuk.']]);
        }

        // Nama pengguna & sandi baru disimpan setelah nomor terbukti milik pendaftar
        $pending = [
            'name'          => trim($data['name']),
            'nama_pengguna' => $namaPengguna,
            'password'      => Hash::make($data['password']),
        ];

        return $this->kirimOtp($otp, $data['phone'], 'register', $pending);
    }

    /** POST /api/auth/login-phone : kirim OTP untuk masuk */
    public function loginPhone(Request $r, OtpService $otp)
    {
        $r->merge(['phone' => $this->normalizePhone($r->input('phone'))]);
        $data = $r->validate(['phone' => 'required|string'], ['phone.required' => 'Nomor WhatsApp tidak valid.']);

        $ada = User::where('no_hp', $data['phone'])->whereNotNull('no_hp_verified_at')->exists();
        if (!$ada) {
            return response()->json(['message' => 'Nomor belum terdaftar. Silakan daftar dulu.'], 404);
        }

        return $this->kirimOtp($otp, $data['phone'], 'login');
    }

    /** POST /api/auth/resend-otp */
    public function resendOtp(Request $r, OtpService $otp)
    {
        $r->merge(['phone' => $this->normalizePhone($r->input('phone'))]);
        $data = $r->validate([
            'phone'   => 'required|string',
            'purpose' => 'required|in:register,login',
        ]);

        if ($data['purpose'] === 'register' && !$otp->getPending($data['phone'])) {
            return response()->json(['message' => 'Sesi pendaftaran berakhir. Silakan daftar ulang.'], 422);
        }
        if (
            $data['purpose'] === 'login'
            && !User::where('no_hp', $data['phone'])->whereNotNull('no_hp_verified_at')->exists()
        ) {
            return response()->json(['message' => 'Nomor belum terdaftar.'], 404);
        }

        return $this->kirimOtp($otp, $data['phone'], $data['purpose']);
    }

    /** POST /api/auth/verify-otp : OTP benar -> {user, token} */
    public function verifyOtp(Request $r, OtpService $otp)
    {
        $r->merge(['phone' => $this->normalizePhone($r->input('phone'))]);
        $data = $r->validate([
            'phone'   => 'required|string',
            'code'    => 'required|digits:6',
            'purpose' => 'required|in:register,login',
        ]);

        try {
            $otp->verify($data['phone'], $data['purpose'], $data['code']);
        } catch (RuntimeException $e) {
            return response()->json(['message' => $e->getMessage()], $e->getCode() ?: 422);
        }

        if ($data['purpose'] === 'register') {
            $pending = $otp->pullPending($data['phone']);
            if (!$pending) {
                return response()->json(['message' => 'Sesi pendaftaran berakhir. Silakan daftar ulang.'], 422);
            }

            $user = User::firstOrNew(['no_hp' => $data['phone']]);
            $user->name = $pending['name'];

            $namaPengguna = $pending['nama_pengguna'] ?? null;
            if ($namaPengguna && ! User::whereRaw('LOWER(nama_pengguna) = ?', [strtolower($namaPengguna)])->where('id', '!=', $user->id ?? 0)->exists()) {
                $user->nama_pengguna = strtolower($namaPengguna);
            }
            if (!empty($pending['password'])) {
                $user->password = $pending['password'];
            }
            $user->no_hp_verified_at = now();
            $user->save();

            $pesan = 'Akun berhasil dibuat. Selamat datang!';
        } else {
            $user = User::where('no_hp', $data['phone'])->whereNotNull('no_hp_verified_at')->first();
            if (!$user) {
                return response()->json(['message' => 'Akun tidak ditemukan.'], 404);
            }
            $pesan = 'Berhasil masuk.';
        }

        return response()->json([
            'message' => $pesan,
            'user'    => $user,
            'token'   => $user->createToken('flutter')->plainTextToken,
        ]);
    }

    // ---------------------------------------------------------------------

    private function kirimOtp(OtpService $otp, string $phone, string $purpose, ?array $pending = null)
    {
        try {
            $otp->send($phone, $purpose, $pending);
        } catch (RuntimeException $e) {
            return response()->json(['message' => $e->getMessage()], $e->getCode() ?: 500);
        }

        return response()->json([
            'message'        => 'Kode OTP sudah dikirim ke WhatsApp kamu.',
            'phone'          => $phone,
            'resend_seconds' => OtpService::RESEND_SECONDS,
        ]);
    }

    /** 0812... / +62812... / 812... -> 62812... (null kalau bukan nomor HP Indonesia) */
    private function normalizePhone(?string $raw): ?string
    {
        $d = preg_replace('/\D+/', '', (string) $raw);
        if ($d === '') return null;

        if (str_starts_with($d, '62')) {
            // sudah benar
        } elseif (str_starts_with($d, '0')) {
            $d = '62' . substr($d, 1);
        } elseif (str_starts_with($d, '8')) {
            $d = '62' . $d;
        } else {
            return null;
        }

        return preg_match('/^628[1-9][0-9]{7,11}$/', $d) ? $d : null;
    }

    public function loginMitra(Request $r)
    {
        $identifier = $r->input('identifier') ?? $r->input('phone') ?? $r->input('no_whatsapp');
        $r->merge(['identifier' => $identifier]);

        $data = $r->validate([
            'identifier' => 'required|string',
            'password'   => 'required|string',
        ]);

        $phone = $this->normalizePhone($data['identifier']);

        $mitra = \App\Models\Mitra::where('no_whatsapp', $data['identifier'])
            ->when($phone, fn($q) => $q->orWhere('no_whatsapp', $phone)
                ->orWhere('no_whatsapp', '0' . substr($phone, 2)))
            ->first();

        if (!$mitra || !$mitra->password || !Hash::check($data['password'], $mitra->password)) {
            throw ValidationException::withMessages([
                'identifier' => ['Nomor WhatsApp atau kata sandi salah.'],
            ]);
        }

        if ($mitra->status_verifikasi !== 'disetujui') {
            return response()->json([
                'status'  => $mitra->status_verifikasi,
                'phone'   => $mitra->no_whatsapp,
                'message' => 'Akun belum disetujui admin (status: ' . $mitra->status_verifikasi . ').',
            ], 403);
        }

        return response()->json([
            'mitra' => $mitra,
            'token' => $mitra->createToken('flutter-mitra')->plainTextToken,
        ]);
    }

    // =====================================================================
    //  LUPA KATA SANDI (PELANGGAN & MITRA via WhatsApp OTP)
    // =====================================================================

    /** POST /api/auth/lupa-sandi/kirim */
    public function kirimOtpResetSandi(Request $r, OtpService $otp)
    {
        $data = $r->validate([
            'identifier' => 'required|string|max:255',
        ], [
            'identifier.required' => 'Masukkan nama pengguna atau nomor HP terdaftar.',
        ]);

        $raw = trim($data['identifier']);
        $targetPhone = $this->resolvePhoneUntukReset($raw);

        if (! $targetPhone) {
            return response()->json([
                'message' => 'Akun dengan nama pengguna atau nomor HP tersebut belum terdaftar atau belum memiliki nomor WhatsApp.',
            ], 404);
        }

        try {
            $otp->send($targetPhone, 'reset_password');
        } catch (RuntimeException $e) {
            return response()->json(['message' => $e->getMessage()], $e->getCode() ?: 500);
        }

        return response()->json([
            'success'        => true,
            'channel'        => 'whatsapp',
            'target'         => $targetPhone,
            'resend_seconds' => OtpService::RESEND_SECONDS,
            'message'        => 'Kode OTP reset sandi sudah dikirim ke WhatsApp kamu.',
        ]);
    }

    /** POST /api/auth/lupa-sandi/reset */
    public function resetSandi(Request $r, OtpService $otp)
    {
        $data = $r->validate([
            'identifier'            => 'required|string|max:255',
            'code'                  => 'required|digits:6',
            'password'              => ['required', 'string', 'min:8', 'max:72', 'regex:/^(?=.*[A-Za-z])(?=.*\d).+$/'],
            'password_confirmation' => 'required|same:password',
        ], [
            'identifier.required'        => 'Nama pengguna atau nomor HP wajib diisi.',
            'code.required'              => 'Kode OTP wajib diisi.',
            'code.digits'                => 'Kode OTP harus 6 digit angka.',
            'password.required'          => 'Kata sandi baru wajib diisi.',
            'password.min'               => 'Kata sandi minimal 8 karakter.',
            'password.regex'             => 'Gunakan kombinasi huruf dan angka.',
            'password_confirmation.same' => 'Konfirmasi kata sandi tidak sama.',
        ]);

        $raw = trim($data['identifier']);
        $targetPhone = $this->resolvePhoneUntukReset($raw);
        if (! $targetPhone) {
            return response()->json(['message' => 'Akun tidak ditemukan.'], 404);
        }

        try {
            $otp->verify($targetPhone, 'reset_password', $data['code']);
        } catch (RuntimeException $e) {
            return response()->json(['message' => $e->getMessage()], $e->getCode() ?: 422);
        }

        $hashBaru = Hash::make($data['password']);
        [$user, $mitra] = $this->cariAkunDariNomor($raw, $targetPhone);

        if (! $user && ! $mitra) {
            return response()->json(['message' => 'Akun tidak ditemukan.'], 404);
        }

        if ($user) {
            $user->forceFill(['password' => $hashBaru])->save();
            $user->tokens()->delete();
        }
        if ($mitra) {
            $mitra->forceFill(['password' => $hashBaru])->save();
        }

        return response()->json([
            'success' => true,
            'message' => 'Kata sandi berhasil diperbarui. Silakan masuk kembali.',
        ]);
    }

    private function resolvePhoneUntukReset(string $raw): ?string
    {
        $phone = $this->normalizePhone($raw);
        if ($phone) {
            [$user, $mitra] = $this->cariAkunDariNomor($raw, $phone);
            return ($user || $mitra) ? $phone : null;
        }

        $user = User::whereRaw('LOWER(nama_pengguna) = ?', [strtolower($raw)])->first();
        if (! $user || empty($user->no_hp)) {
            return null;
        }

        return $this->normalizePhone($user->no_hp);
    }

    private function sudahTerdaftarSebagaiMitra(string $phone): bool
    {
        $lokal = '0' . substr($phone, 2);
        return Mitra::where('no_whatsapp', $phone)
            ->orWhere('no_whatsapp', $lokal)
            ->exists();
    }

    private function cariAkunDariNomor(string $raw, string $phone): array
    {
        $lokal = '0' . substr($phone, 2);
        $user = User::where('no_hp', $raw)
            ->orWhere('no_hp', $phone)
            ->orWhere('no_hp', $lokal)
            ->orWhereRaw('LOWER(nama_pengguna) = ?', [strtolower($raw)])
            ->first();

        $mitra = Mitra::where('no_whatsapp', $raw)
            ->orWhere('no_whatsapp', $phone)
            ->orWhere('no_whatsapp', $lokal)
            ->first();

        return [$user, $mitra];
    }
}