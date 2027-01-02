<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\SimpanUlasanRequest;
use App\Models\LokasiPembeli;
use App\Models\Notifikasi;
use App\Models\Pesanan;
use App\Models\Produk;
use App\Services\ModerasiService;
use App\Services\PembatalanPesananService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;

class PesananController extends Controller
{
    const BIAYA_LAYANAN = 2000;
    const FAKTOR_CO2 = 2.5; // kg CO2e per kg makanan

    /** GET /api/pesanan */
    public function index(Request $r)
    {
        ModerasiService::prosesPesananKedaluwarsaDenganJeda(null, (int) $r->user()->id);

        $data = Pesanan::with(['mitra', 'produk', 'user', 'ulasan', 'lokasiPembeli'])
            ->where('user_id', $r->user()->id)
            ->latest()
            ->get()
            ->map->toApi();

        return response()->json(['data' => $data]);
    }

    /** GET /api/pesanan/{kode} */
    public function show(Request $r, string $kode)
    {
        ModerasiService::prosesPesananKedaluwarsaDenganJeda(null, (int) $r->user()->id);

        $p = Pesanan::with(['mitra', 'produk', 'user', 'ulasan', 'lokasiPembeli'])
            ->where('user_id', $r->user()->id)
            ->where(function ($q) use ($kode) {
                $q->where('kode', $kode)->orWhere('id', $kode);
            })
            ->firstOrFail();

        return response()->json(['data' => $p->toApi()]);
    }

    /** POST /api/pesanan */
    public function store(Request $r)
    {
        ModerasiService::prosesPesananKedaluwarsaDenganJeda();
        $user = $r->user()->fresh();
        if ($user && ModerasiService::apakahPelangganDiblokir($user)) {
            return response()->json([
                'success' => false,
                'message' => ModerasiService::pesanBlokirPelanggan($user),
            ], 403);
        }

        $data = $r->validate([
            'produk_id' => 'required|exists:produks,id',
            'qty'       => 'required|integer|min:1|max:20',
            'metode'    => 'nullable|string|max:30',
            'catatan'   => 'nullable|string|max:500',
        ]);

        $pesanan = DB::transaction(function () use ($data, $r) {
            $produk = Produk::with('mitra')->lockForUpdate()->findOrFail($data['produk_id']);
            if ($produk->draf || !$produk->aktif || $produk->stok < $data['qty']) {
                abort(422, 'Stok produk tidak mencukupi.');
            }
            if (!$produk->mitra || $produk->mitra->status_verifikasi !== 'disetujui' || ModerasiService::apakahMitraNonaktif($produk->mitra)) {
                abort(422, 'Toko sedang tidak aktif atau belum terverifikasi.');
            }
            if ($produk->tipe === Produk::TIPE_DIMAKAN && $produk->kadaluarsa && $produk->kadaluarsa->lessThanOrEqualTo(now('Asia/Jakarta'))) {
                abort(422, 'Produk sudah melewati batas kedaluwarsa.');
            }
            $produk->decrement('stok', $data['qty']);

            $mitra   = $produk->mitra;
            $makanan = round($produk->berat_kg * $data['qty'], 2);
            $isSedekah = ($produk->skema_harga === 'sedekah') || ((int)$produk->harga === 0);
            $aturan = \App\Models\AturanHarga::aktif();
            $biayaLayanan = $isSedekah ? 0 : (int) $aturan->biaya_layanan;
            $hargaSatuan = $isSedekah ? 0 : (int) $produk->harga;
            $total = ($data['qty'] * $hargaSatuan) + $biayaLayanan;

            $batasRespons = ($isSedekah || $total <= 0)
                ? now('Asia/Jakarta')->addMinutes((int) config('pesanan.batas_respons_menit', 15))
                : null;

            $baru = Pesanan::create([
                'kode'              => $this->buatKode(),
                'user_id'           => $r->user()->id,
                'produk_id'         => $produk->id,
                'id_mitra'          => $produk->id_mitra,
                'penjual'           => $mitra?->nama_usaha ?: 'Mitra LastBite',
                'inisial'           => $mitra?->inisial ?: 'LB',
                'alamat'            => $mitra?->alamat ?: 'Alamat toko',
                'produk'            => $produk->nama,
                'skema_harga'       => $isSedekah ? 'sedekah' : 'diskon',
                'nilai_sedekah'     => $isSedekah ? (($produk->harga_asli ?? 0) * $data['qty']) : 0,
                'gambar'            => $produk->gambar,
                'qty'               => $data['qty'],
                'harga_satuan'      => $hargaSatuan,
                'harga_asli_satuan' => $produk->harga_asli ?? $produk->harga,
                'biaya_layanan'     => $biayaLayanan,
                'total'             => $total,
                'metode'            => $isSedekah ? 'Sedekah (Gratis)' : ($data['metode'] ?? 'QRIS'),
                'status'            => 'menunggu',
                'status_bayar'      => ($isSedekah || $total <= 0) ? 'lunas' : 'belum',
                'makanan'           => $makanan,
                'co2'               => round($makanan * self::FAKTOR_CO2, 2),
                'catatan'           => $data['catatan'] ?? null,
                'estimasi_menit'    => 20,
                'batas_respons'     => $batasRespons,
            ]);

            if ($produk->id_mitra) {
                Notifikasi::kirimKeMitra(
                    (int) $produk->id_mitra,
                    'pesanan_baru',
                    'Pesanan Baru Masuk',
                    "Pesanan #{$baru->kode} ({$data['qty']}x {$produk->nama}) menunggu konfirmasi toko.",
                    'pesanan_baru',
                    'pesanan',
                    $baru->id
                );

                $sisaStok = max(0, (int) $produk->stok);
                if ($sisaStok > 0 && $sisaStok <= 3) {
                    Notifikasi::kirimKeMitra(
                        (int) $produk->id_mitra,
                        'stok_menipis',
                        'Stok Hampir Habis',
                        "Stok {$produk->nama} tersisa {$sisaStok} paket lagi.",
                        'stok_menipis',
                        'produk',
                        $produk->id
                    );
                }
            }

            return $baru;
        });

        return response()->json([
            'message' => 'Pesanan berhasil dibuat',
            'data'    => $pesanan->load(['mitra', 'produk', 'user'])->toApi(),
        ], 201);
    }

    private function buatKode(): string
    {
        do {
            $kode = 'LB-' . now()->format('ymd') . '-' . str_pad((string) random_int(1, 9999), 4, '0', STR_PAD_LEFT);
        } while (Pesanan::where('kode', $kode)->exists());
        return $kode;
    }

    /**
     * POST /api/pesanan/{kode}/batal
     * POST /api/orders/{order_id}/cancel
     * Pembeli hanya bisa membatalkan pesanan miliknya saat status Menunggu Konfirmasi.
     */
    public function batal(Request $r, string $kode)
    {
        $hasil = PembatalanPesananService::batalkanOlehPembeli((int) $r->user()->id, $kode);

        if (! $hasil['ok']) {
            return response()->json([
                'success' => false,
                'code'    => $hasil['code'],
                'message' => $hasil['message'],
            ], $hasil['http_status']);
        }

        return response()->json([
            'success'       => true,
            'message'       => $hasil['message'],
            'refund_status' => $hasil['refund']['status'] ?? 'tidak_perlu',
            'refund_manual' => ($hasil['refund']['status'] ?? '') === 'manual',
            'data'          => $hasil['data'],
        ]);
    }

    /** POST /api/pesanan/{kode}/rating */
    public function rating(SimpanUlasanRequest $r, string $kode)
    {
        $r->merge(['kode_pesanan' => $kode]);
        return app(UlasanController::class)->store($r);
    }
}
