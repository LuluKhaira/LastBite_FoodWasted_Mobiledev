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

        $daftar = Notifikasi::where('penerima_tipe', 'pelanggan')
            ->where('penerima_id', $user->id)
            ->latest('id')
            ->limit(50)
            ->get()
            ->map->toApi()
            ->values();

        return response()->json(['data' => $daftar]);
    }

    /** POST /api/notifikasi/baca (pelanggan login) */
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

    /** POST /api/mitra/notifikasi */
    public function mitra(Request $request): JsonResponse
    {
        $mitra = $this->cariMitra($request);
        if (! $mitra) {
            return response()->json(['success' => false, 'message' => 'Data mitra tidak ditemukan.', 'data' => []], 404);
        }

        $daftar = Notifikasi::where('penerima_tipe', 'mitra')
            ->where('penerima_id', $mitra->id_mitra)
            ->latest('id')
            ->limit(50)
            ->get()
            ->map->toApi()
            ->values();

        return response()->json(['success' => true, 'data' => $daftar]);
    }

    /** POST /api/mitra/notifikasi/baca */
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
