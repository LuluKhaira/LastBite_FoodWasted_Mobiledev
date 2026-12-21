<?php

namespace App\Http\Controllers\Api\dashboard_mitra;

use App\Http\Controllers\Controller;
use App\Models\LokasiPembeli;
use App\Models\Mitra;
use App\Models\Notifikasi;
use App\Models\Pesanan;
use App\Models\Produk;
use App\Services\ModerasiService;
use App\Services\PembayaranRefundService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class MitraPesananController extends Controller
{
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

    /**
     * POST /mitra/pesanan   { phone, tab }
     * POST /partner/orders  { phone, tab }
     * tab: 'semua' | 'baru' | 'diproses' | 'siap' | 'riwayat'
     */
    public function index(Request $r): JsonResponse
    {
        $phone = $r->input('phone');
        $tab   = strtolower((string) $r->input('tab', 'semua'));

        $mitra = $this->cariMitra($phone);
        if (! $mitra) {
            return response()->json([
                'data'    => [],
                'message' => 'Mitra tidak ditemukan untuk nomor ' . $phone,
            ], 200);
        }

        ModerasiService::prosesPesananKedaluwarsaDenganJeda();

        $q = Pesanan::with(['mitra', 'produk', 'user', 'ulasan', 'lokasiPembeli'])
            ->where('id_mitra', $mitra->id_mitra);

        switch ($tab) {
            case 'baru':
                $q->whereIn('status', ['menunggu', 'diproses']);
                break;

            case 'diproses':
                $q->whereIn('status', ['diproses']);
                break;

            case 'siap':
                $q->whereIn('status', ['siap']);
                break;

            case 'riwayat':
            case 'selesai':
                $q->whereIn('status', ['selesai', 'dibatalkan', 'ditolak', 'tidak_diambil']);
                break;

            case 'semua':
            default:
                break;
        }

        $data = $q->latest('id')->get()->map(fn (Pesanan $p) => $p->toApi());

        return response()->json(['data' => $data]);
    }

    /**
     * POST|GET /api/mitra/pesanan/{kode}
     * Mengambil ulang detail pesanan terbaru untuk Detail Pesanan mitra.
     */
    public function show(Request $r, string $kode): JsonResponse
    {
        $p = $this->milik($r, $kode);
        $p->load(['mitra', 'produk', 'user', 'ulasan', 'lokasiPembeli']);

        return response()->json(['data' => $p->toApi()]);
    }

    /**
     * POST /api/mitra/pesanan/{kode}/terima
     * Mengubah status menunggu -> diproses & menyimpan diterima_pada.
     */
    public function terima(Request $r, string $kode): JsonResponse
    {
        $p = $this->milik($r, $kode);

        if ($p->apakahStatusFinal()) {
            return response()->json([
                'success' => false,
                'message' => 'Pesanan sudah kedaluwarsa dan tidak bisa diproses.',
            ], 422);
        }

        if ($p->status !== 'menunggu') {
            return response()->json([
                'success' => false,
                'message' => 'Pesanan ini tidak dalam status menunggu konfirmasi.',
            ], 422);
        }

        if ($p->status_bayar !== 'lunas' && (int) $p->total > 0) {
            return response()->json([
                'success' => false,
                'message' => 'Pembeli belum menyelesaikan pembayaran.',
            ], 422);
        }

        if ($p->batas_respons && now('Asia/Jakarta')->greaterThan($p->batas_respons)) {
            return response()->json([
                'success' => false,
                'message' => 'Pesanan sudah kedaluwarsa dan tidak bisa diproses.',
            ], 422);
        }

        $p->update([
            'status'        => 'diproses',
            'diterima_pada' => now('Asia/Jakarta'),
        ]);

        if ($p->user_id) {
            Notifikasi::create([
                'penerima_tipe'  => 'pelanggan',
                'penerima_id'    => $p->user_id,
                'judul'          => 'Pesanan Diterima Toko',
                'pesan'          => "Pesanan #{$p->kode} sedang disiapkan oleh toko.",
                'jenis'          => 'pesanan_diproses',
                'is_peringatan'  => false,
                'referensi_tipe' => 'pesanan',
                'referensi_id'   => $p->id,
            ]);
        }

        return response()->json(['data' => $p->fresh(['mitra', 'produk', 'user', 'ulasan', 'lokasiPembeli'])->toApi()]);
    }

    /**
     * POST /api/mitra/pesanan/{kode}/siap
     * POST /api/partner/orders/{order_id}/ready
     * Mengubah status diproses -> siap.
     */
    public function siap(Request $r, string $kode): JsonResponse
    {
        $p = $this->milik($r, $kode);

        if ($p->apakahStatusFinal()) {
            return response()->json([
                'success' => false,
                'message' => 'Pesanan sudah kedaluwarsa dan tidak bisa diproses.',
            ], 422);
        }

        if ($p->status !== 'diproses') {
            $pesan = $p->status === 'menunggu'
                ? 'Pesanan belum diterima. Tekan Terima terlebih dahulu sebelum menandai siap.'
                : 'Pesanan ini tidak dalam status sedang disiapkan.';
            return response()->json([
                'success' => false,
                'message' => $pesan,
            ], 422);
        }

        $batasSiap = $p->hitungBatasSiap();
        if ($batasSiap && now('Asia/Jakarta')->greaterThan($batasSiap)) {
            return response()->json([
                'success' => false,
                'message' => 'Pesanan sudah kedaluwarsa dan tidak bisa diproses.',
            ], 422);
        }

        $p->update([
            'status'      => 'siap',
            'siap_at'     => now('Asia/Jakarta'),
            'batas_ambil' => now('Asia/Jakarta')->addHours(2),
            'kode_ambil'  => $p->kode_ambil ?: $this->buatKodeAmbil(),
        ]);

        if ($p->user_id) {
            Notifikasi::create([
                'penerima_tipe'  => 'pelanggan',
                'penerima_id'    => $p->user_id,
                'judul'          => 'Pesanan Siap Diambil',
                'pesan'          => "Pesanan #{$p->kode} sudah siap. Tunjukkan kode {$p->kode_ambil} saat mengambil di toko.",
                'jenis'          => 'pesanan_siap',
                'is_peringatan'  => false,
                'referensi_tipe' => 'pesanan',
                'referensi_id'   => $p->id,
            ]);
        }

        return response()->json(['data' => $p->fresh(['mitra', 'produk', 'user', 'ulasan', 'lokasiPembeli'])->toApi()]);
    }

    /**
     * POST /api/mitra/pesanan/{kode}/tolak
     * Tolak hanya boleh dari status menunggu & sebelum melewati batas_respons.
     */
    public function tolak(Request $r, string $kode): JsonResponse
    {
        $p = $this->milik($r, $kode);

        if ($p->apakahStatusFinal()) {
            return response()->json([
                'success' => false,
                'message' => 'Pesanan sudah kedaluwarsa dan tidak bisa diproses.',
            ], 422);
        }

        if ($p->status !== 'menunggu') {
            return response()->json([
                'success' => false,
                'message' => 'Pesanan yang sudah diterima atau siap tidak dapat ditolak.',
            ], 422);
        }

        if ($p->batas_respons && now('Asia/Jakarta')->greaterThan($p->batas_respons)) {
            return response()->json([
                'success' => false,
                'message' => 'Pesanan sudah kedaluwarsa dan tidak bisa diproses.',
            ], 422);
        }

        DB::transaction(function () use ($p) {
            if ($p->produk_id) {
                $produk = Produk::find($p->produk_id);
                $masihBerlaku = $produk && $produk->aktif && (! $produk->kadaluarsa || $produk->kadaluarsa->greaterThan(now('Asia/Jakarta')));
                if ($masihBerlaku) {
                    $produk->increment('stok', (int) $p->qty);
                }
            }

            PembayaranRefundService::refundPenuh($p, 'Ditolak oleh toko');

            $p->update([
                'status'          => 'dibatalkan',
                'dibatalkan_pada' => now('Asia/Jakarta'),
                'alasan_batal'    => 'ditolak oleh mitra',
            ]);

            LokasiPembeli::where('pesanan_id', $p->id)->delete();

            if ($p->user_id) {
                Notifikasi::create([
                    'penerima_tipe'  => 'pelanggan',
                    'penerima_id'    => $p->user_id,
                    'judul'          => 'Pesanan Dibatalkan Toko',
                    'pesan'          => "Maaf, pesanan #{$p->kode} ditolak oleh toko. Dana dikembalikan penuh.",
                    'jenis'          => 'pesanan_ditolak',
                    'is_peringatan'  => false,
                    'referensi_tipe' => 'pesanan',
                    'referensi_id'   => $p->id,
                ]);
            }
        });

        return response()->json(['data' => $p->fresh(['mitra', 'produk', 'user', 'ulasan', 'lokasiPembeli'])->toApi()]);
    }

    /**
     * POST /api/mitra/pesanan/{kode}/ambil
     * POST /api/mitra/pesanan/verify-pickup
     * POST /api/partner/orders/verify-pickup
     */
    public function ambil(Request $r, ?string $kode = null): JsonResponse
    {
        $mitra = $this->cariMitra($r->input('phone'));
        if (! $mitra) {
            return response()->json(['ok' => false, 'message' => 'Mitra tidak ditemukan.'], 404);
        }

        $kodeAmbil = $r->input('pickup_code') ?? $r->input('kode_ambil');
        $kodeAmbil = $kodeAmbil ? strtoupper(preg_replace('/\s+/', '', $kodeAmbil)) : null;

        $kodePesanan = $kode ?? $r->input('kode');
        $kodePesanan = $kodePesanan ? ltrim(trim($kodePesanan), '#') : null;

        if (! $kodePesanan && ! $kodeAmbil) {
            return response()->json([
                'ok'      => false,
                'message' => 'Kode pengambilan wajib diisi.',
            ], 422);
        }

        $query = Pesanan::where('id_mitra', $mitra->id_mitra);
        if ($kodePesanan) {
            $query->where('kode', $kodePesanan);
        }
        if ($kodeAmbil) {
            $query->where('kode_ambil', $kodeAmbil);
        }

        $p = $query->first();
        if (! $p) {
            return response()->json([
                'ok'      => false,
                'message' => $kodeAmbil
                    ? 'Kode pengambilan salah atau bukan untuk pesanan ini.'
                    : 'Pesanan tidak ditemukan atau bukan milik toko ini.',
            ], 404);
        }

        if ($p->apakahStatusFinal()) {
            return response()->json([
                'ok'      => false,
                'message' => 'Pesanan sudah kedaluwarsa dan tidak bisa diproses.',
            ], 422);
        }

        if ($p->status !== 'siap') {
            return response()->json([
                'ok'      => false,
                'message' => 'Pesanan belum ditandai siap. Tandai siap dulu ya.',
            ], 422);
        }

        if ($p->batas_ambil && now('Asia/Jakarta')->greaterThan($p->batas_ambil)) {
            return response()->json([
                'ok'      => false,
                'message' => 'Pesanan sudah kedaluwarsa dan tidak bisa diproses.',
            ], 422);
        }

        $pendapatan = max(0, (int) ($p->harga_satuan * $p->qty));

        DB::transaction(function () use ($p, $mitra, $pendapatan) {
            $p->update(['status' => 'selesai', 'diambil_at' => now('Asia/Jakarta')]);
            LokasiPembeli::where('pesanan_id', $p->id)->delete();
            $mitra->increment('saldo', $pendapatan);

            if ($p->user_id) {
                Notifikasi::create([
                    'penerima_tipe'  => 'pelanggan',
                    'penerima_id'    => $p->user_id,
                    'judul'          => 'Pesanan Selesai Diambil',
                    'pesan'          => "Pesanan #{$p->kode} telah selesai diambil. Yuk beri ulasan untuk toko!",
                    'jenis'          => 'pesanan_selesai',
                    'is_peringatan'  => false,
                    'referensi_tipe' => 'pesanan',
                    'referensi_id'   => $p->id,
                ]);
            }

            Notifikasi::kirimKeMitra(
                (int) $mitra->id_mitra,
                'pesanan_diambil',
                'Pesanan Sudah Diambil',
                "Pesanan #{$p->kode} ({$p->qty}x {$p->produk}) telah diambil pembeli. Saldo +Rp " . number_format($pendapatan, 0, ',', '.') . '.',
                'pesanan_selesai',
                'pesanan',
                $p->id
            );
        });
        $mitra->refresh();

        return response()->json([
            'ok'            => true,
            'message'       => 'Pengambilan berhasil.',
            'data'          => $p->fresh(['mitra', 'produk', 'user', 'ulasan', 'lokasiPembeli'])->toApi(),
            'pendapatan'    => $pendapatan,
            'saldo_terbaru' => (int) $mitra->saldo,
        ]);
    }

    private function milik(Request $r, string $kode): Pesanan
    {
        $mitra = $this->cariMitra($r->input('phone'));
        if (! $mitra) {
            abort(404, 'Mitra tidak ditemukan.');
        }

        $p = Pesanan::where('id_mitra', $mitra->id_mitra)
            ->where('kode', $kode)
            ->first();

        if (! $p) {
            abort(404, 'Pesanan tidak ditemukan.');
        }

        return $p;
    }

    private function buatKodeAmbil(): string
    {
        do {
            $kode = 'LB-' . str_pad((string) random_int(0, 999999), 6, '0', STR_PAD_LEFT);
        } while (Pesanan::where('kode_ambil', $kode)->exists());

        return $kode;
    }
}
