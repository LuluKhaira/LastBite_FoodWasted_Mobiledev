<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Mitra;
use App\Models\Notifikasi;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class NotifikasiController extends Controller
{
    /** GET /api/notifikasi (pelanggan login) */
    public function pelanggan(Request $request): JsonResponse
    {
        $user = $request->user();
        abort_unless($user, 401, 'Unauthenticated.');

        return $this->daftarUntuk('pelanggan', (int) $user->id);
    }

    /** GET /api/notifikasi/unread-count */
    public function unreadPelanggan(Request $request): JsonResponse
    {
        $user = $request->user();
        abort_unless($user, 401, 'Unauthenticated.');

        $count = Notifikasi::where('penerima_tipe', 'pelanggan')
            ->where('penerima_id', $user->id)
            ->whereNull('dibaca_pada')
            ->count();

        return response()->json(['belum_dibaca' => (int) $count]);
    }

    /** POST /api/notifikasi/{id}/baca */
    public function bacaSatuPelanggan(Request $request, int $id): JsonResponse
    {
        $user = $request->user();
        abort_unless($user, 401, 'Unauthenticated.');

        Notifikasi::where('id', $id)
            ->where('penerima_tipe', 'pelanggan')
            ->where('penerima_id', $user->id)
            ->whereNull('dibaca_pada')
            ->update(['dibaca_pada' => now()]);

        return response()->json(['success' => true]);
    }

    /** POST /api/notifikasi/baca atau /api/notifikasi/baca-semua */
    public function bacaPelanggan(Request $request): JsonResponse
    {
        $user = $request->user();
        abort_unless($user, 401, 'Unauthenticated.');

        Notifikasi::where('penerima_tipe', 'pelanggan')
            ->where('penerima_id', $user->id)
            ->whereNull('dibaca_pada')
            ->update(['dibaca_pada' => now()]);

        return response()->json(['success' => true]);
    }

    /** DELETE /api/notifikasi/{id} */
    public function hapusPelanggan(Request $request, int $id): JsonResponse
    {
        $user = $request->user();
        abort_unless($user, 401, 'Unauthenticated.');

        $deleted = Notifikasi::where('id', $id)
            ->where('penerima_tipe', 'pelanggan')
            ->where('penerima_id', $user->id)
            ->delete();

        return response()->json(['success' => $deleted > 0]);
    }

    /** POST /api/mitra/notifikasi */
    public function mitra(Request $request): JsonResponse
    {
        $mitra = $this->cariMitra($request);
        if (! $mitra) {
            return response()->json([
                'success'      => false,
                'message'      => 'Data mitra tidak ditemukan.',
                'data'         => [],
                'belum_dibaca' => 0,
                'pengaturan'   => Mitra::defaultPengaturanNotifikasi(),
            ], 404);
        }

        $daftar = Notifikasi::where('penerima_tipe', 'mitra')
            ->where('penerima_id', (int) $mitra->id_mitra)
            ->latest('id')
            ->limit(80)
            ->get()
            ->map->toApi()
            ->values();

        $belumDibaca = Notifikasi::where('penerima_tipe', 'mitra')
            ->where('penerima_id', (int) $mitra->id_mitra)
            ->whereNull('dibaca_pada')
            ->count();

        return response()->json([
            'success'      => true,
            'belum_dibaca' => (int) $belumDibaca,
            'data'         => $daftar,
            'pengaturan'   => $mitra->pengaturanNotifikasiLengkap(),
        ]);
    }

    /** POST /api/mitra/notifikasi/pengaturan */
    public function pengaturanMitra(Request $request): JsonResponse
    {
        $mitra = $this->cariMitra($request);
        if (! $mitra) {
            return response()->json(['success' => false, 'message' => 'Data mitra tidak ditemukan.'], 404);
        }

        return response()->json([
            'success'    => true,
            'pengaturan' => $mitra->pengaturanNotifikasiLengkap(),
        ]);
    }

    /** POST /api/mitra/notifikasi/pengaturan/simpan */
    public function simpanPengaturanMitra(Request $request): JsonResponse
    {
        $mitra = $this->cariMitra($request);
        if (! $mitra) {
            return response()->json(['success' => false, 'message' => 'Data mitra tidak ditemukan.'], 404);
        }

        $defaults = Mitra::defaultPengaturanNotifikasi();
        $masuk = $request->input('pengaturan');
        if (! is_array($masuk)) {
            $masuk = $request->only(array_keys($defaults));
        }

        $bersih = $mitra->pengaturanNotifikasiLengkap();
        foreach (array_keys($defaults) as $k) {
            if (array_key_exists($k, $masuk)) {
                $bersih[$k] = filter_var($masuk[$k], FILTER_VALIDATE_BOOLEAN);
            }
        }

        $mitra->forceFill([
            'pengaturan_notifikasi' => $bersih,
        ])->save();

        return response()->json([
            'success'    => true,
            'message'    => 'Pengaturan notifikasi tersimpan.',
            'pengaturan' => $bersih,
        ]);
    }

    /** POST /api/mitra/notifikasi/unread-count */
    public function unreadMitra(Request $request): JsonResponse
    {
        $mitra = $this->cariMitra($request);
        if (! $mitra) {
            return response()->json(['success' => false, 'belum_dibaca' => 0], 404);
        }

        $count = Notifikasi::where('penerima_tipe', 'mitra')
            ->where('penerima_id', $mitra->id_mitra)
            ->whereNull('dibaca_pada')
            ->count();

        return response()->json(['success' => true, 'belum_dibaca' => (int) $count]);
    }

    /** POST /api/mitra/notifikasi/{id}/baca */
    public function bacaSatuMitra(Request $request, int $id): JsonResponse
    {
        $mitra = $this->cariMitra($request);
        if (! $mitra) {
            return response()->json(['success' => false, 'message' => 'Data mitra tidak ditemukan.'], 404);
        }

        Notifikasi::where('id', $id)
            ->where('penerima_tipe', 'mitra')
            ->where('penerima_id', $mitra->id_mitra)
            ->whereNull('dibaca_pada')
            ->update(['dibaca_pada' => now()]);

        return response()->json(['success' => true]);
    }

    /** POST /api/mitra/notifikasi/baca atau /api/mitra/notifikasi/baca-semua */
    public function bacaMitra(Request $request): JsonResponse
    {
        $mitra = $this->cariMitra($request);
        if (! $mitra) {
            return response()->json(['success' => false, 'message' => 'Data mitra tidak ditemukan.'], 404);
        }

        Notifikasi::where('penerima_tipe', 'mitra')
            ->where('penerima_id', $mitra->id_mitra)
            ->whereNull('dibaca_pada')
            ->update(['dibaca_pada' => now()]);

        return response()->json(['success' => true]);
    }

    /** DELETE /api/mitra/notifikasi/{id} atau POST /api/mitra/notifikasi/{id}/hapus */
    public function hapusMitra(Request $request, int $id): JsonResponse
    {
        $mitra = $this->cariMitra($request);
        if (! $mitra) {
            return response()->json(['success' => false, 'message' => 'Data mitra tidak ditemukan.'], 404);
        }

        $deleted = Notifikasi::where('id', $id)
            ->where('penerima_tipe', 'mitra')
            ->where('penerima_id', $mitra->id_mitra)
            ->delete();

        return response()->json(['success' => $deleted > 0]);
    }

    private function daftarUntuk(string $tipe, int $id): JsonResponse
    {
        $daftar = Notifikasi::where('penerima_tipe', $tipe)
            ->where('penerima_id', $id)
            ->latest('id')
            ->limit(80)
            ->get()
            ->map->toApi()
            ->values();

        $belumDibaca = Notifikasi::where('penerima_tipe', $tipe)
            ->where('penerima_id', $id)
            ->whereNull('dibaca_pada')
            ->count();

        return response()->json([
            'success'      => true,
            'belum_dibaca' => (int) $belumDibaca,
            'data'         => $daftar,
        ]);
    }

    private function cariMitra(Request $request): ?Mitra
    {
        $raw = $request->phone ?? $request->phoneNumber;
        if (! $raw) {
            return null;
        }

        $bersih = preg_replace('/[^0-9]/', '', $raw);

        return Mitra::where('no_whatsapp', $raw)
            ->orWhere('no_whatsapp', $bersih)
            ->orWhere('no_whatsapp', '0' . ltrim($bersih, '0'))
            ->orWhere('no_whatsapp', '62' . ltrim($bersih, '0'))
            ->first();
    }
}
