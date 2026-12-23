<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Mitra;
use App\Models\Produk;
use App\Models\Ulasan;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Schema;

class PetaController extends Controller
{
    /**
     * GET /api/peta/toko
     * Mengembalikan daftar toko disetujui yang sudah memiliki koordinat lokasi
     * dan memiliki minimal 1 produk aktif (stok > 0, belum kadaluarsa, belum lewat batas waktu ambil).
     */
    public function tokoTerdekat(Request $request)
    {
        $latPembeli = $request->filled('lat') ? (float) $request->lat : 1.1300;
        $lngPembeli = $request->filled('lng') ? (float) $request->lng : 104.0500;
        $radiusMeter = $request->filled('radius_m') ? (int) $request->radius_m : null;

        $nowWib = now('Asia/Jakarta');
        $jamSekarang = $nowWib->format('H:i:s');

        $query = Mitra::query()
            ->where('status_verifikasi', 'disetujui')
            ->where(function ($q) use ($nowWib) {
                $q->whereNull('dinonaktifkan_sampai')
                    ->orWhere('dinonaktifkan_sampai', '<=', $nowWib);
            })
            ->whereNotNull('latitude')
            ->whereNotNull('longitude')
            ->where('latitude', '!=', 0)
            ->where('longitude', '!=', 0);

        if (Schema::hasColumn('mitras', 'status_buka')) {
            $query->where(function ($q) {
                $q->where('status_buka', 1)->orWhereNull('status_buka');
            });
        }

        $mitras = $query->with([
            'produks' => function ($q) use ($nowWib) {
                $q->with(['kategori', 'kategoriAsli', 'targetKategori'])
                    ->where('aktif', true)
                    ->where(function ($w) {
                        $w->where('draf', false)->orWhereNull('draf');
                    })
                    ->where('stok', '>', 0)
                    ->where(function ($w) use ($nowWib) {
                        $w->whereNull('kadaluarsa')
                            ->orWhere('kadaluarsa', '>', $nowWib);
                    })
                    ->orderBy('stok')
                    ->orderByDesc('rating');
            },
        ])->get();

        $ringkasanMap = Ulasan::ringkasanPerMitra($mitras->pluck('id_mitra')->all());
        $hasil = [];

        foreach ($mitras as $mitra) {
            $latToko = (float) $mitra->latitude;
            $lngToko = (float) $mitra->longitude;

            $produkAktif = $mitra->produks->filter(function (Produk $p) use ($nowWib, $jamSekarang) {
                return $this->masihBisaDiambil($p, $nowWib, $jamSekarang);
            })->values();

            if ($produkAktif->isEmpty()) {
                continue;
            }

            $jarakKm = Produk::haversine($latPembeli, $lngPembeli, $latToko, $lngToko);
            $jarakMeter = (int) round($jarakKm * 1000);

            if ($radiusMeter !== null && $radiusMeter > 0 && $jarakMeter > $radiusMeter) {
                continue;
            }

            // Estimasi jalan kaki rata-rata 4.5 km/jam (75 meter/menit)
            $estimasiJalanMenit = max(1, (int) ceil($jarakMeter / 75));

            $ringkasanToko = $ringkasanMap[(int) $mitra->id_mitra] ?? ['rata_rata' => 0.0, 'jumlah' => 0];

            $produkItems = $produkAktif->map(function (Produk $p) use ($latPembeli, $lngPembeli, $nowWib, $ringkasanToko) {
                $api = $p->toApi($latPembeli, $lngPembeli, $ringkasanToko);
                $cepatHabis = $this->apakahCepatHabis($p, $nowWib);
                $selesai = $p->waktu_selesai ? substr((string) $p->waktu_selesai, 0, 5) : null;

                $api['cepat_habis'] = $cepatHabis;
                $api['batas_ambil'] = $selesai ? "Batas {$selesai} WIB" : 'Ambil hari ini';
                $api['kuota'] = (int) ($p->kuota ?? $p->stok);
                return $api;
            })->values();

            // Prioritaskan produk cepat habis -> konsumsi manusia -> rating tertinggi
            $produkUnggulan = $produkItems->sort(function ($a, $b) {
                $ch = ($b['cepat_habis'] ? 1 : 0) <=> ($a['cepat_habis'] ? 1 : 0);
                if ($ch !== 0) {
                    return $ch;
                }
                $dm = ($a['tipe'] === Produk::TIPE_DIMAKAN ? 0 : 1) <=> ($b['tipe'] === Produk::TIPE_DIMAKAN ? 0 : 1);
                if ($dm !== 0) {
                    return $dm;
                }
                return ((float) ($b['rating'] ?? 0)) <=> ((float) ($a['rating'] ?? 0));
            })->first();

            $adaCepatHabis = $produkItems->contains(fn ($p) => $p['cepat_habis'] === true);
            $ratingToko = (float) ($ringkasanToko['rata_rata'] ?? 0.0);
            $jumlahUlasan = (int) ($ringkasanToko['jumlah'] ?? 0);
            $totalStok = (int) $produkItems->sum('stok');

            $hasil[] = [
                'id_mitra'              => $mitra->id_mitra,
                'nama_usaha'            => $mitra->nama_usaha ?? 'Toko Mitra',
                'inisial'               => $mitra->inisial ?? strtoupper(substr((string) ($mitra->nama_usaha ?? 'T'), 0, 1)),
                'foto_profil'           => $mitra->fotoProfilUrl(),
                'alamat'                => $mitra->alamat ?? '',
                'latitude'              => $latToko,
                'longitude'             => $lngToko,
                'jarak_km'              => round($jarakKm, 2),
                'jarak_meter'           => $jarakMeter,
                'estimasi_jalan_menit'  => $estimasiJalanMenit,
                'rating'                => $jumlahUlasan > 0 ? round($ratingToko, 1) : 0.0,
                'jumlah_ulasan'         => $jumlahUlasan,
                'jumlah_produk_aktif'   => $produkItems->count(),
                'total_stok'            => $totalStok,
                'cepat_habis'           => $adaCepatHabis,
                'produk_unggulan'       => $produkUnggulan,
                'produk_aktif'          => $produkItems->all(),
            ];
        }

        // Prioritaskan yang cepat habis di rekomendasi, lalu urutkan berdasarkan jarak terdekat
        usort($hasil, function ($a, $b) {
            $cepat = ($b['cepat_habis'] ? 1 : 0) <=> ($a['cepat_habis'] ? 1 : 0);
            if ($cepat !== 0) {
                return $cepat;
            }
            return $a['jarak_meter'] <=> $b['jarak_meter'];
        });

        return response()->json([
            'success' => true,
            'data'    => $hasil,
            'meta'    => [
                'lat'   => $latPembeli,
                'lng'   => $lngPembeli,
                'total' => count($hasil),
            ],
        ]);
    }

    private function masihBisaDiambil(Produk $p, Carbon $nowWib, string $jamSekarang): bool
    {
        if (! empty($p->kadaluarsa)) {
            $exp = Carbon::parse($p->kadaluarsa, 'Asia/Jakarta');
            if ($exp->lessThanOrEqualTo($nowWib)) {
                return false;
            }
        }

        $selesai = trim((string) ($p->waktu_selesai ?? ''));
        $mulai = trim((string) ($p->waktu_mulai ?? ''));
        if ($selesai !== '' && $selesai !== '00:00:00') {
            $selesaiNorm = strlen($selesai) === 5 ? $selesai . ':00' : $selesai;
            $mulaiNorm = $mulai !== '' ? (strlen($mulai) === 5 ? $mulai . ':00' : $mulai) : '00:00:00';

            if ($selesaiNorm >= $mulaiNorm && $jamSekarang > $selesaiNorm) {
                return false;
            }
        }

        return true;
    }

    private function apakahCepatHabis(Produk $p, Carbon $nowWib): bool
    {
        $stok = (int) ($p->stok ?? 0);
        $kuota = (int) ($p->kuota ?? 0);

        if ($stok > 0 && ($stok <= 3 || ($kuota > 0 && ($stok / $kuota) <= 0.3))) {
            return true;
        }

        if (! empty($p->kadaluarsa)) {
            $exp = Carbon::parse($p->kadaluarsa, 'Asia/Jakarta');
            $menitSisa = $nowWib->diffInMinutes($exp, false);
            if ($menitSisa >= 0 && $menitSisa <= 120) {
                return true;
            }
        }

        $selesai = trim((string) ($p->waktu_selesai ?? ''));
        if ($selesai !== '' && $selesai !== '00:00:00') {
            try {
                $batas = Carbon::today('Asia/Jakarta')->setTimeFromTimeString($selesai);
                $menitSisa = $nowWib->diffInMinutes($batas, false);
                if ($menitSisa >= 0 && $menitSisa <= 90) {
                    return true;
                }
            } catch (\Throwable $e) {
            }
        }

        return false;
    }
}
