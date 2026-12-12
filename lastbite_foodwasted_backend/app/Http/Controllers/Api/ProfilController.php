<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Mitra;
use App\Models\Notifikasi;
use App\Models\Pesanan;
use App\Models\User;
use App\Services\ModerasiService;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class ProfilController extends Controller
{
    /** Nama kolom nomor HP di tabel users (dari migration tambah_no_hp_ke_users_table). */
    private const KOLOM_HP = 'no_hp';

    /** Tiap sekian paket yang sudah diambil, level penyelamat naik 1. */
    private const PAKET_PER_LEVEL = 5;

    /** GET /api/profil */
    public function show(Request $r): JsonResponse
    {
        abort_unless($r->user(), 401, 'Unauthenticated.');
        ModerasiService::prosesPesananKedaluwarsaDenganJeda();
        $user = ModerasiService::sinkronkanStatusPelanggan($r->user()->fresh());

        return response()->json(['data' => $this->payload($user)]);
    }

    /** PUT|POST /api/profil {name, username?, phone?, foto?, hapus_foto?} */
    public function update(Request $r): JsonResponse
    {
        $v = $r->validate([
            'name'       => 'required|string|min:2|max:100',
            'username'   => ['nullable', 'string', 'min:3', 'max:8', 'regex:/^[A-Za-z0-9_]+$/'],
            'phone'      => 'nullable|string|max:20',
            'foto'       => 'nullable|image|mimes:jpg,jpeg,png,webp|max:4096',
            'hapus_foto' => 'nullable|boolean',
        ], [
            'name.required'  => 'Nama wajib diisi.',
            'name.min'       => 'Nama minimal 2 karakter.',
            'username.min'   => 'Username minimal 3 karakter.',
            'username.max'   => 'Username maksimal 8 karakter.',
            'username.regex' => 'Username hanya boleh huruf, angka, dan garis bawah (_).',
            'foto.image'     => 'File foto profil harus berupa gambar.',
            'foto.mimes'     => 'Format foto harus JPG, PNG, atau WEBP.',
            'foto.max'       => 'Ukuran foto maksimal 4 MB.',
        ]);

        $u = $r->user();
        abort_unless($u, 401, 'Unauthenticated.');
        $data = ['name' => trim($v['name'])];

        if ($r->has('username')) {
            $uname = strtolower(trim((string) ($v['username'] ?? '')));
            if ($uname !== '') {
                $dipakaiUname = User::whereRaw('LOWER(username) = ?', [$uname])
                    ->where('id', '!=', $u->id)
                    ->exists();
                if ($dipakaiUname) {
                    throw ValidationException::withMessages(['username' => 'Username sudah dipakai akun lain.']);
                }
                $data['username'] = $uname;
            }
        }

        if (! empty($v['phone'])) {
            $hp = $this->normalisasiHp($v['phone']);
            if (! preg_match('/^62\d{8,13}$/', $hp)) {
                throw ValidationException::withMessages(['phone' => 'Format nomor HP tidak valid (contoh: 0812xxxx atau +62812xxxx).']);
            }
            $dipakai = User::where(self::KOLOM_HP, $hp)->where('id', '!=', $u->id)->exists();
            if ($dipakai) {
                throw ValidationException::withMessages(['phone' => 'Nomor HP sudah dipakai akun lain.']);
            }
            $lokal = '0' . substr($hp, 2);
            $dipakaiMitra = Mitra::where('no_whatsapp', $hp)->orWhere('no_whatsapp', $lokal)->exists();
            if ($dipakaiMitra) {
                throw ValidationException::withMessages(['phone' => 'Nomor HP ini sudah terdaftar sebagai akun mitra.']);
            }
            $data[self::KOLOM_HP] = $hp;
        }

        if ($r->hasFile('foto')) {
            $file = $r->file('foto');
            $ext = strtolower($file->getClientOriginalExtension() ?: 'jpg');
            $namaFile = 'user_' . $u->id . '_' . time() . '_' . uniqid() . '.' . $ext;
            $folder = storage_path('app/public/pelanggan/profil');
            if (! is_dir($folder)) {
                @mkdir($folder, 0775, true);
            }
            $file->move($folder, $namaFile);
            $this->hapusFileFotoLama($u->foto_profil ?? null);
            $data['foto_profil'] = 'pelanggan/profil/' . $namaFile;
        } elseif ($r->boolean('hapus_foto')) {
            $this->hapusFileFotoLama($u->foto_profil ?? null);
            $data['foto_profil'] = null;
        }

        $u->forceFill($data)->save();

        return response()->json(['data' => $this->payload($u->fresh())]);
    }

    private function payload(User $u): array
    {
        // statistik hanya dari pesanan yang sudah DIAMBIL (status selesai)
        $q = Pesanan::where('user_id', $u->id)->where('status', 'selesai');

        $paket = (int) (clone $q)->sum('qty');
        $kg    = round((float) (clone $q)->sum('makanan'), 2);
        $hemat = (int) (clone $q)->value(DB::raw(
            'COALESCE(SUM(GREATEST(CAST(harga_asli_satuan AS SIGNED) - CAST(harga_satuan AS SIGNED), 0) * qty), 0)'
        ));

        $nama  = (string) $u->name;
        $kata  = preg_split('/\s+/', trim($nama), -1, PREG_SPLIT_NO_EMPTY) ?: [];
        $inisial = '';
        foreach (array_slice($kata, 0, 2) as $k) {
            $inisial .= mb_strtoupper(mb_substr($k, 0, 1));
        }

        $diblokir = ModerasiService::apakahPelangganDiblokir($u);
        $pesanBlokir = ModerasiService::pesanBlokirPelanggan($u);
        $notifikasiBelumDibaca = Notifikasi::where('penerima_tipe', 'pelanggan')
            ->where('penerima_id', $u->id)
            ->whereNull('dibaca_pada')
            ->count();

        return [
            'name'               => $nama,
            'username'           => (string) ($u->username ?? ''),
            'email'              => (string) ($u->email ?? ''),
            'phone'              => (string) ($u->{self::KOLOM_HP} ?? ''),
            'foto_profil'        => $u->fotoProfilUrl(),
            'inisial'            => $inisial,
            'is_vip'             => false,                       // belum ada fitur langganan
            'level'              => 1 + intdiv($paket, self::PAKET_PER_LEVEL),
            'kg_diselamatkan'    => $kg,
            'paket_diselamatkan' => $paket,
            'hemat_rupiah'       => $hemat,
            'voucher_tersedia'   => 0,                           // belum ada tabel voucher
            'metode_bayar'       => '',                          // belum ada fitur simpan metode bayar

            // moderasi & peringatan pelanggan
            'jumlah_peringatan'        => (int) ($u->jumlah_peringatan ?? 0),
            'batas_peringatan'         => ModerasiService::batasPeringatan(),
            'diblokir'                 => $diblokir,
            'diblokir_sampai'          => $diblokir && $u->diblokir_sampai ? Carbon::parse($u->diblokir_sampai)->toIso8601String() : null,
            'diblokir_sampai_teks'     => $diblokir && $u->diblokir_sampai ? ModerasiService::formatTanggalJam(Carbon::parse($u->diblokir_sampai)) : null,
            'pesan_blokir'             => $pesanBlokir,
            'notifikasi_belum_dibaca'  => (int) $notifikasiBelumDibaca,

            // dipakai halaman Keamanan Akun
            'email_terverifikasi'  => ! empty($u->email_verified_at),
            'punya_password'       => ! empty($u->password),
            'password_diubah_hari' => $u->password_changed_at
                ? (int) abs(Carbon::parse($u->password_changed_at)->diffInDays(now()))
                : null,
        ];
    }

    /** 0812... / +62812... / 62812... -> 62812... */
    private function normalisasiHp(string $hp): string
    {
        $d = preg_replace('/\D+/', '', $hp);
        if (str_starts_with($d, '0')) {
            $d = '62' . substr($d, 1);
        } elseif (str_starts_with($d, '8')) {
            $d = '62' . $d;
        }
        return $d;
    }

    private function hapusFileFotoLama(?string $path): void
    {
        if (! $path) {
            return;
        }
        $clean = ltrim(trim($path), '/');
        if (! str_starts_with($clean, 'pelanggan/profil/')) {
            return;
        }
        foreach ([storage_path('app/public/' . $clean), public_path('storage/' . $clean)] as $lokasi) {
            if (is_file($lokasi)) {
                @unlink($lokasi);
            }
        }
    }
}