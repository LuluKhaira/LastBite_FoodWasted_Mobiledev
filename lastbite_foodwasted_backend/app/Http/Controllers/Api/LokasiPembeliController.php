<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\LokasiPembeli;
use App\Models\Mitra;
use App\Models\Pesanan;
use App\Models\Produk;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class LokasiPembeliController extends Controller
{
    /**
     * POST /api/pesanan/{kode}/lokasi (Pelanggan pemilik pesanan, status siap).
     * Selalu menimpa posisi terakhir dan menolak jika status bukan siap diambil.
     */
    public function perbaruiPelanggan(Request $request, string $kode): JsonResponse
    {
        $pesanan = Pesanan::where('user_id', $request->user()->id)
            ->where(fn ($q) => $q->where('kode', $kode)->orWhere('id', $kode))
            ->first();

        if (! $pesanan) {
            return response()->json([
                'success' => false,
                'message' => 'Pesanan tidak ditemukan.',
            ], 404);
        }

        if ($pesanan->status !== 'siap' && $pesanan->status !== Pesanan::STATUS_READY_FOR_PICKUP) {
            LokasiPembeli::where('pesanan_id', $pesanan->id)->delete();
            return response()->json([
                'success' => false,
                'message' => 'Berbagi lokasi hanya tersedia saat pesanan siap diambil.',
            ], 422);
        }

        $data = $request->validate([
            'berbagi_lokasi' => 'required|boolean',
            'latitude'       => 'required_if:berbagi_lokasi,true,1|nullable|numeric|between:-90,90',
            'longitude'      => 'required_if:berbagi_lokasi,true,1|nullable|numeric|between:-180,180',
        ]);

        if (! $request->boolean('berbagi_lokasi')) {
            LokasiPembeli::where('pesanan_id', $pesanan->id)->delete();
            return response()->json([
                'success'        => true,
                'berbagi_lokasi' => false,
                'message'        => 'Berbagi lokasi dihentikan.',
            ]);
        }

        $waktu = now('Asia/Jakarta');
        $lokasi = LokasiPembeli::updateOrCreate(
            ['pesanan_id' => $pesanan->id],
            [
                'latitude'        => (float) $data['latitude'],
                'longitude'       => (float) $data['longitude'],
                'berbagi_lokasi'  => true,
                'diperbarui_pada' => $waktu,
            ]
        );

        return response()->json([
            'success'         => true,
            'berbagi_lokasi'  => true,
            'latitude'        => (float) $lokasi->latitude,
            'longitude'       => (float) $lokasi->longitude,
            'diperbarui_pada' => $lokasi->diperbarui_pada?->copy()->timezone('Asia/Jakarta')->toIso8601String(),
        ]);
    }

    /**
     * DELETE /api/pesanan/{kode}/lokasi (Hentikan berbagi lokasi pelanggan).
     */
    public function hentikanPelanggan(Request $request, string $kode): JsonResponse
    {
        $pesanan = Pesanan::where('user_id', $request->user()->id)
            ->where(fn ($q) => $q->where('kode', $kode)->orWhere('id', $kode))
            ->first();

        if (! $pesanan) {
            return response()->json([
                'success' => false,
                'message' => 'Pesanan tidak ditemukan.',
            ], 404);
        }

        LokasiPembeli::where('pesanan_id', $pesanan->id)->delete();

        return response()->json([
            'success'        => true,
            'berbagi_lokasi' => false,
            'message'        => 'Berbagi lokasi telah dihentikan.',
        ]);
    }

    /**
     * POST|GET /api/mitra/pesanan/{kode}/lokasi-pembeli
     * Hanya dapat diakses oleh mitra pemilik pesanan dan saat status = siap.
     */
    public function lokasiMitra(Request $request, string $kode): JsonResponse
    {
        $mitra = $this->cariMitra($request->input('phone'));
        if (! $mitra) {
            return response()->json([
                'success' => false,
                'message' => 'Mitra tidak ditemukan.',
            ], 404);
        }

        $pesanan = Pesanan::where('kode', $kode)->first();
        if (! $pesanan) {
            return response()->json([
                'success' => false,
                'message' => 'Pesanan tidak ditemukan.',
            ], 404);
        }

        if ((int) $pesanan->id_mitra !== (int) $mitra->id_mitra) {
            return response()->json([
                'success' => false,
                'message' => 'Anda tidak memiliki izin mengakses lokasi pesanan ini.',
            ], 403);
        }

        if ($pesanan->status !== 'siap' && $pesanan->status !== Pesanan::STATUS_READY_FOR_PICKUP) {
            LokasiPembeli::where('pesanan_id', $pesanan->id)->delete();
            return response()->json([
                'success'        => true,
                'berbagi_lokasi' => false,
                'latitude'       => null,
                'longitude'      => null,
                'diperbarui_pada' => null,
                'detik_lalu'     => null,
                'jarak_meter'    => null,
                'waktu_server'   => now('Asia/Jakarta')->toIso8601String(),
                'message'        => 'Lokasi hanya tersedia saat pesanan siap diambil.',
            ]);
        }

        $lokasi = LokasiPembeli::where('pesanan_id', $pesanan->id)->first();
        if (! $lokasi || ! $lokasi->berbagi_lokasi || $lokasi->latitude === null || $lokasi->longitude === null) {
            return response()->json([
                'success'        => true,
                'berbagi_lokasi' => false,
                'latitude'       => null,
                'longitude'      => null,
                'diperbarui_pada' => null,
                'detik_lalu'     => null,
                'jarak_meter'    => null,
                'waktu_server'   => now('Asia/Jakarta')->toIso8601String(),
            ]);
        }

        $jarakMeter = null;
        if ($mitra->latitude && $mitra->longitude) {
            $jarakMeter = (int) round(
                Produk::haversine(
                    (float) $mitra->latitude,
                    (float) $mitra->longitude,
                    (float) $lokasi->latitude,
                    (float) $lokasi->longitude
                ) * 1000
            );
        }

        $detikLalu = $lokasi->diperbarui_pada
            ? (int) max(0, now('Asia/Jakarta')->diffInSeconds($lokasi->diperbarui_pada, true))
            : 0;

        return response()->json([
            'success'         => true,
            'berbagi_lokasi'  => true,
            'latitude'        => (float) $lokasi->latitude,
            'longitude'       => (float) $lokasi->longitude,
            'diperbarui_pada' => $lokasi->diperbarui_pada?->copy()->timezone('Asia/Jakarta')->toIso8601String(),
            'detik_lalu'      => $detikLalu,
            'jarak_meter'     => $jarakMeter,
            'toko_lat'        => $mitra->latitude ? (float) $mitra->latitude : null,
            'toko_lng'        => $mitra->longitude ? (float) $mitra->longitude : null,
            'waktu_server'    => now('Asia/Jakarta')->toIso8601String(),
        ]);
    }

    private function cariMitra(?string $phone): ?Mitra
    {
        if (! $phone) {
            return null;
        }

        $bersih = preg_replace('/[^0-9]/', '', $phone);
        $kandidat = array_unique([
            $phone,
            $bersih,
            preg_replace('/^0/', '62', $bersih),
            preg_replace('/^62/', '0', $bersih),
            '+' . $bersih,
        ]);

        return Mitra::whereIn('no_whatsapp', $kandidat)->first();
    }
}
