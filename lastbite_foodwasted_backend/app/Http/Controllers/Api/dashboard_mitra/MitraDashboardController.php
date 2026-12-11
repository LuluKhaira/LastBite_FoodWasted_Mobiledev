<?php

namespace App\Http\Controllers\Api\dashboard_mitra;

use App\Http\Controllers\Controller;
use App\Models\Mitra;
use App\Models\Notifikasi;
use App\Models\Ulasan;
use App\Services\ModerasiService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

class MitraDashboardController extends Controller
{
    // Data untuk layar dashboard mitra di Flutter
    public function show(Request $request)
    {
        $mitra = $this->mitraDariRequest($request);

        if (! $mitra) {
            return response()->json([
                'success' => false,
                'message' => 'Data mitra tidak ditemukan untuk nomor: ' . ($request->phone ?? $request->phoneNumber)
            ], 404);
        }

        if ($mitra->status_verifikasi !== 'disetujui') {
            return response()->json(['success' => false, 'message' => 'Akun mitra belum disetujui admin.'], 403);
        }

        $mitra = ModerasiService::sinkronkanStatusMitra($mitra);
        $nonaktif = ModerasiService::apakahMitraNonaktif($mitra);
        $pesanNonaktif = ModerasiService::pesanNonaktifMitra($mitra);
        $notifikasiBelumDibaca = Notifikasi::where('penerima_tipe', 'mitra')
            ->where('penerima_id', $mitra->id_mitra)
            ->whereNull('dibaca_pada')
            ->count();
        $riwayatPeringatan = Notifikasi::where('penerima_tipe', 'mitra')
            ->where('penerima_id', $mitra->id_mitra)
            ->where('is_peringatan', true)
            ->latest('id')
            ->limit(20)
            ->get()
            ->map->toApi()
            ->values();

        $idMitra = $mitra->id_mitra;

        // Status toko buka/tutup
        $buka = Schema::hasColumn($mitra->getTable(), 'status_buka') ? (bool) $mitra->status_buka : true;

        $jamRaw = Schema::hasColumn($mitra->getTable(), 'jam_operasional')
            ? $mitra->jam_operasional
            : null;
        if (is_string($jamRaw)) {
            $jamDecoded = json_decode($jamRaw, true);
        } elseif (is_array($jamRaw)) {
            $jamDecoded = $jamRaw;
        } else {
            $jamDecoded = [];
        }
        $jamLengkap = is_array($jamDecoded) && count($jamDecoded) > 0;

        $lat = Schema::hasColumn($mitra->getTable(), 'latitude') && $mitra->latitude !== null
            ? (float) $mitra->latitude
            : null;
        $lng = Schema::hasColumn($mitra->getTable(), 'longitude') && $mitra->longitude !== null
            ? (float) $mitra->longitude
            : null;
        $lokasiLengkap = $lat !== null && $lng !== null && $lat != 0.0 && $lng != 0.0;

        $dasar = DB::table('pesanans')->where('id_mitra', $idMitra);

        // Aktif = belum selesai/dibatalkan (sesuaikan nama status dengan yang dipakai aplikasi)
        $pesananAktif = (clone $dasar)->whereNotIn('status', ['selesai', 'dibatalkan'])->count();

        $hariIni = (clone $dasar)
            ->whereDate('created_at', now()->toDateString())
            ->where('status', '!=', 'dibatalkan');

        $pesananHariIni    = (clone $hariIni)->count();
        $pendapatanHariIni = (float) (clone $hariIni)->sum(DB::raw('harga_satuan * qty'));
        $porsiHariIni      = (int)   (clone $hariIni)->sum('qty');
        $co2HariIni        = (float) (clone $hariIni)->sum('co2');
        $porsiSedekah      = (int)   (clone $hariIni)->where('skema_harga', 'sedekah')->sum('qty');
        $nilaiSedekah      = (float) (clone $hariIni)->where('skema_harga', 'sedekah')->sum('nilai_sedekah');

        $ulasanQuery = Ulasan::where('id_mitra', $idMitra);
        $jumlahUlasan = (int) (clone $ulasanQuery)->count();
        $ratingRata = $jumlahUlasan > 0
            ? round((float) (clone $ulasanQuery)->avg('rating'), 1)
            : 0.0;

        $surplus = DB::table('produks')
            ->where('id_mitra', $idMitra)
            ->where('aktif', 1)
            ->where('stok', '>', 0)
            ->orderByDesc('id')
            ->limit(10)
            ->get([
                'id as id_produk', 'nama as nama_produk',
                'harga_asli', 'harga as harga_diskon', 'stok', 'waktu_selesai',
                'skema_harga', 'gambar',
            ])
            ->map(function ($p) {
                $path = $p->gambar ? ltrim($p->gambar, '/') : null;
                $url = null;
                if ($path) {
                    if (!str_starts_with($path, 'http://') && !str_starts_with($path, 'https://')) {
                        $url = request()->root() . '/api/foto/' . $path;
                    } else {
                        $url = $path;
                    }
                }
                $p->gambar_url = $url;
                $p->image_url = $url;
                return $p;
            });

        return response()->json([
            'success' => true,
            'data' => [
                'toko' => [
                    'id_mitra'      => (int) $mitra->id_mitra,
                    'nama'          => $mitra->nama_usaha ?? 'Toko Mitra',
                    'alamat'        => $mitra->alamat ?? '',
                    'buka'          => $buka,
                    'latitude'      => $lat,
                    'longitude'     => $lng,
                    'rating_rata'   => $ratingRata,
                    'jumlah_ulasan' => $jumlahUlasan,
                ],
                'jam_operasional_lengkap' => $jamLengkap,
                'lokasi_lengkap'          => $lokasiLengkap,
                'pesanan_aktif' => $pesananAktif,
                'ringkasan' => [
                    'pesanan_hari_ini'    => $pesananHariIni,
                    'pendapatan_hari_ini' => $pendapatanHariIni,
                    'porsi_terselamatkan' => $porsiHariIni,
                    'co2_kg'              => $co2HariIni,
                    'porsi_sedekah'       => $porsiSedekah,
                    'nilai_sedekah'       => $nilaiSedekah,
                    'rating_rata'         => $ratingRata,
                    'jumlah_ulasan'       => $jumlahUlasan,
                ],
                'surplus' => $surplus,
                'moderasi' => [
                    'jumlah_peringatan'       => (int) ($mitra->jumlah_peringatan ?? 0),
                    'batas_peringatan'        => ModerasiService::batasPeringatan(),
                    'nonaktif'                => $nonaktif,
                    'dinonaktifkan_sampai'    => $nonaktif && $mitra->dinonaktifkan_sampai
                        ? \Illuminate\Support\Carbon::parse($mitra->dinonaktifkan_sampai)->toIso8601String()
                        : null,
                    'pesan_nonaktif'          => $pesanNonaktif,
                    'notifikasi_belum_dibaca' => (int) $notifikasiBelumDibaca,
                    'riwayat_peringatan'      => $riwayatPeringatan,
                ],
            ],
        ], 200);
    }

    public function setStatusToko(Request $request)
    {
        $rawPhone = $request->phone ?? $request->phoneNumber;
        $request->merge(['phone' => $rawPhone]);

        $request->validate([
            'phone' => 'required|string',
            'buka' => 'required|boolean',
        ]);

        $mitra = $this->mitraDariRequest($request);

        if (! $mitra) {
            return response()->json(['success' => false, 'message' => 'Data mitra tidak ditemukan.'], 404);
        }

        if ($mitra->status_verifikasi !== 'disetujui') {
            return response()->json(['success' => false, 'message' => 'Akun mitra belum disetujui admin.'], 403);
        }

        $mitra = ModerasiService::sinkronkanStatusMitra($mitra);
        $nonaktif = ModerasiService::apakahMitraNonaktif($mitra);
        $pesanNonaktif = ModerasiService::pesanNonaktifMitra($mitra);
        $notifikasiBelumDibaca = Notifikasi::where('penerima_tipe', 'mitra')
            ->where('penerima_id', $mitra->id_mitra)
            ->whereNull('dibaca_pada')
            ->count();
        $riwayatPeringatan = Notifikasi::where('penerima_tipe', 'mitra')
            ->where('penerima_id', $mitra->id_mitra)
            ->where('is_peringatan', true)
            ->latest('id')
            ->limit(20)
            ->get()
            ->map->toApi()
            ->values();

        if (! Schema::hasColumn($mitra->getTable(), 'status_buka')) {
            return response()->json(['success' => false, 'message' => 'Kolom status_buka belum dibuat di database.'], 422);
        }

        Mitra::where('id_mitra', $mitra->id_mitra)->update(['status_buka' => $request->boolean('buka')]);

        return response()->json(['success' => true, 'buka' => $request->boolean('buka')], 200);
    }

    public function updateLokasi(Request $request)
    {
        $rawPhone = $request->phone ?? $request->phoneNumber;
        $request->merge(['phone' => $rawPhone]);

        $request->validate([
            'phone'     => 'required|string',
            'latitude'  => 'required|numeric|between:-90,90',
            'longitude' => 'required|numeric|between:-180,180',
            'alamat'    => 'required|string|max:500',
        ], [
            'latitude.required'  => 'Koordinat latitude wajib ditentukan.',
            'longitude.required' => 'Koordinat longitude wajib ditentukan.',
            'alamat.required'    => 'Alamat toko wajib diisi.',
        ]);

        $mitra = $this->mitraDariRequest($request);
        if (! $mitra) {
            return response()->json(['success' => false, 'message' => 'Data mitra tidak ditemukan.'], 404);
        }

        $lat = round((float) $request->latitude, 7);
        $lng = round((float) $request->longitude, 7);
        if ($lat == 0.0 && $lng == 0.0) {
            return response()->json(['success' => false, 'message' => 'Titik koordinat lokasi tidak valid.'], 422);
        }

        $update = [
            'alamat'     => trim($request->alamat),
            'latitude'   => $lat,
            'longitude'  => $lng,
            'updated_at' => now(),
        ];

        if (Schema::hasColumn($mitra->getTable(), 'lokasi_diperbarui_pada')) {
            $update['lokasi_diperbarui_pada'] = now();
        }

        DB::table($mitra->getTable())
            ->where('id_mitra', $mitra->id_mitra)
            ->update($update);

        return response()->json([
            'success' => true,
            'message' => 'Lokasi toko berhasil disimpan.',
            'data'    => [
                'latitude'  => $lat,
                'longitude' => $lng,
                'alamat'    => trim($request->alamat),
            ],
        ], 200);
    }

    private function mitraDariRequest(Request $request): ?Mitra
    {
        // Mendukung parameter 'phone' atau 'phoneNumber' dari Flutter
        $raw = $request->phone ?? $request->phoneNumber;
        if (!$raw) return null;

        $nomorBersih = preg_replace('/[^0-9]/', '', $raw);

        // Cari berdasarkan berbagai variasi format nomor WhatsApp di database
        return Mitra::where('no_whatsapp', $raw)
            ->orWhere('no_whatsapp', $nomorBersih)
            ->orWhere('no_whatsapp', '0' . ltrim($nomorBersih, '0'))
            ->orWhere('no_whatsapp', '62' . ltrim($nomorBersih, '0'))
            ->first();
    }

    // Nama tabel diambil dari model kalau ada, kalau tidak pakai nama bawaan
    private function tabelDari(string $model, string $cadangan): string
    {
        $kelas = "App\\Models\\{$model}";

        return class_exists($kelas) ? (new $kelas)->getTable() : $cadangan;
    }
}