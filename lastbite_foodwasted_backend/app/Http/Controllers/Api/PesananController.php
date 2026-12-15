<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\SimpanUlasanRequest;
use App\Models\Notifikasi;
use App\Models\Pesanan;
use App\Models\Produk;
use App\Services\ModerasiService;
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
        ModerasiService::prosesPesananKedaluwarsaDenganJeda();

        $data = Pesanan::with(['mitra', 'produk', 'user', 'ulasan'])
            ->where('user_id', $r->user()->id)
            ->latest()
            ->get()
            ->map->toApi();

        return response()->json(['data' => $data]);
    }

    /** GET /api/pesanan/{kode} */
    public function show(Request $r, string $kode)
    {
        $p = Pesanan::with(['mitra', 'produk', 'user', 'ulasan'])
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
                'status_bayar'      => $isSedekah ? 'lunas' : 'belum',
                'makanan'           => $makanan,
                'co2'               => round($makanan * self::FAKTOR_CO2, 2),
                'catatan'           => $data['catatan'] ?? null,
                'estimasi_menit'    => 20,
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
     * Pembatalan hanya bisa sebelum "Siap Diambil"
     */
    public function batal(Request $r, string $kode)
    {
        $p = Pesanan::where('user_id', $r->user()->id)
            ->where(function ($q) use ($kode) {
                $q->where('kode', $kode)->orWhere('id', $kode);
            })
            ->firstOrFail();

        // Validasi: Cek apakah status pesanan masih WAITING_PREPARATION (menunggu)
        if ($p->status === 'siap' || $p->status === Pesanan::STATUS_READY_FOR_PICKUP) {
            return response()->json([
                'success' => false,
                'message' => 'Pesanan tidak dapat dibatalkan karena sudah siap.',
            ], 422);
        }

        if (in_array($p->status, ['selesai', 'dibatalkan', Pesanan::STATUS_COMPLETED, Pesanan::STATUS_CANCELLED])) {
            return response()->json([
                'success' => false,
                'message' => 'Pesanan sudah ' . $p->status . ' dan tidak bisa dibatalkan.',
            ], 422);
        }

        DB::transaction(function () use ($p) {
            // 1. Restock produk
            Produk::where('id', $p->produk_id)->increment('stok', $p->qty);

            // 2. Refund jika sudah bayar
            if ($p->status_bayar === 'lunas' && $p->midtrans_order_id && $p->total > 0) {
                try {
                    \Midtrans\Config::$serverKey    = config('services.midtrans.server_key');
                    \Midtrans\Config::$isProduction = (bool) config('services.midtrans.is_production');
                    \Midtrans\Transaction::refund($p->midtrans_order_id, [
                        'amount' => (int) $p->total,
                        'reason' => 'Dibatalkan oleh pelanggan',
                    ]);
                } catch (\Throwable $e) {
                    Log::warning('Midtrans Refund info: ' . $e->getMessage());
                }
                $p->status_bayar = 'refund';
            }

            // 3. Ubah status menjadi CANCELLED
            $p->status = 'dibatalkan';
            $p->save();

            if ($p->id_mitra) {
                Notifikasi::kirimKeMitra(
                    (int) $p->id_mitra,
                    'pesanan_batal',
                    'Pesanan Dibatalkan Pelanggan',
                    "Pesanan #{$p->kode} telah dibatalkan oleh pelanggan.",
                    'pesanan_dibatalkan',
                    'pesanan',
                    $p->id
                );
            }

            Log::info("Pesanan {$p->kode} dibatalkan oleh user {$p->user_id}. Stok produk #{$p->produk_id} dikembalikan (+{$p->qty}).");
        });

        return response()->json([
            'success' => true,
            'message' => 'Pesanan berhasil dibatalkan. Pengembalian dana penuh telah diproses.',
            'data'    => $p->fresh(['mitra', 'produk', 'user'])->toApi(),
        ]);
    }

    /** POST /api/pesanan/{kode}/rating */
    public function rating(SimpanUlasanRequest $r, string $kode)
    {
        $r->merge(['kode_pesanan' => $kode]);
        return app(UlasanController::class)->store($r);
    }
}
