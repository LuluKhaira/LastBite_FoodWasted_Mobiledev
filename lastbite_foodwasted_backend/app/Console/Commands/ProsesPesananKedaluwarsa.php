<?php

namespace App\Console\Commands;

use App\Models\LokasiPembeli;
use App\Models\Notifikasi;
use App\Models\Pesanan;
use App\Models\Produk;
use App\Services\PembayaranRefundService;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;

class ProsesPesananKedaluwarsa extends Command
{
    protected $signature = 'pesanan:proses-kedaluwarsa';

    protected $description = 'Membatalkan pesanan menunggu lewat batas_respons dan pesanan diproses lewat batas siap (plus retry refund)';

    public function handle(): int
    {
        $sekarang = now('Asia/Jakarta');
        $toleransi = (int) config('pesanan.toleransi_siap_menit', 10);

        // Ambil snapshot ID pesanan yang memenuhi syarat sebelum 1 query bulk UPDATE
        $kandidatMenunggu = Pesanan::with(['produk'])
            ->where('status', 'menunggu')
            ->whereNotNull('batas_respons')
            ->where('batas_respons', '<', $sekarang)
            ->where(fn ($q) => $q->where('status_bayar', 'lunas')
                ->orWhere('total', '<=', 0)
                ->orWhere('skema_harga', 'sedekah'))
            ->get();

        // 1. Satu query UPDATE untuk status = menunggu lewat batas_respons
        $jmlMenunggu = 0;
        if ($kandidatMenunggu->isNotEmpty()) {
            $jmlMenunggu = DB::table('pesanans')
                ->where('status', 'menunggu')
                ->whereNotNull('batas_respons')
                ->where('batas_respons', '<', $sekarang)
                ->where(fn ($q) => $q->where('status_bayar', 'lunas')
                    ->orWhere('total', '<=', 0)
                    ->orWhere('skema_harga', 'sedekah'))
                ->update([
                    'status'          => 'dibatalkan',
                    'dibatalkan_pada' => $sekarang,
                    'alasan_batal'    => 'tidak direspons mitra',
                    'updated_at'      => $sekarang,
                ]);
        }

        // Ambil snapshot ID pesanan diproses yang melewati diterima_pada + estimasi_menit + toleransi
        $kandidatDiproses = Pesanan::with(['produk'])
            ->where('status', 'diproses')
            ->whereNotNull('diterima_pada')
            ->whereRaw('DATE_ADD(diterima_pada, INTERVAL (estimasi_menit + ?) MINUTE) < ?', [$toleransi, $sekarang])
            ->where(fn ($q) => $q->where('status_bayar', 'lunas')
                ->orWhere('total', '<=', 0)
                ->orWhere('skema_harga', 'sedekah'))
            ->get();

        // 2. Satu query UPDATE untuk status = diproses lewat batas siap
        $jmlDiproses = 0;
        if ($kandidatDiproses->isNotEmpty()) {
            $jmlDiproses = DB::table('pesanans')
                ->where('status', 'diproses')
                ->whereNotNull('diterima_pada')
                ->whereRaw('DATE_ADD(diterima_pada, INTERVAL (estimasi_menit + ?) MINUTE) < ?', [$toleransi, $sekarang])
                ->where(fn ($q) => $q->where('status_bayar', 'lunas')
                    ->orWhere('total', '<=', 0)
                    ->orWhere('skema_harga', 'sedekah'))
                ->update([
                    'status'          => 'dibatalkan',
                    'dibatalkan_pada' => $sekarang,
                    'alasan_batal'    => 'mitra gagal menyiapkan',
                    'updated_at'      => $sekarang,
                ]);
        }

        $semuaTerbatal = $kandidatMenunggu->concat($kandidatDiproses);

        if ($semuaTerbatal->isNotEmpty()) {
            LokasiPembeli::whereIn('pesanan_id', $semuaTerbatal->pluck('id')->all())->delete();

            foreach ($kandidatMenunggu as $p) {
                $this->prosesPascaBatal(
                    $p->fresh(),
                    'tidak direspons mitra',
                    "Pesanan #{$p->kode} dibatalkan otomatis karena toko tidak merespons dalam batas waktu."
                );
            }

            foreach ($kandidatDiproses as $p) {
                $this->prosesPascaBatal(
                    $p->fresh(),
                    'mitra gagal menyiapkan',
                    "Pesanan #{$p->kode} dibatalkan otomatis karena melewati estimasi waktu penyiapan toko."
                );
            }
        }

        // Retry refund untuk pesanan yang terlanjur dibatalkan otomatis namun API refund sempat gagal
        $retryList = Pesanan::where('status', 'dibatalkan')
            ->where('status_bayar', 'lunas')
            ->whereNotNull('midtrans_order_id')
            ->where('total', '>', 0)
            ->whereNotNull('alasan_batal')
            ->get();

        foreach ($retryList as $r) {
            PembayaranRefundService::refundPenuh($r, (string) ($r->alasan_batal ?: 'Pembatalan otomatis sistem'));
        }

        $this->info("Selesai. Dibatalkan otomatis - menunggu: {$jmlMenunggu}, diproses: {$jmlDiproses}.");

        return self::SUCCESS;
    }

    private function prosesPascaBatal(?Pesanan $pesanan, string $alasan, string $pesanPelanggan): void
    {
        if (! $pesanan) {
            return;
        }

        if ($pesanan->produk_id) {
            $produk = Produk::find($pesanan->produk_id);
            $masihBerlaku = $produk
                && $produk->aktif
                && (! $produk->kadaluarsa || $produk->kadaluarsa->greaterThan(now('Asia/Jakarta')));

            if ($masihBerlaku) {
                $produk->increment('stok', (int) $pesanan->qty);
            }
        }

        PembayaranRefundService::refundPenuh($pesanan, $alasan);

        if ($pesanan->user_id) {
            Notifikasi::create([
                'penerima_tipe'  => 'pelanggan',
                'penerima_id'    => $pesanan->user_id,
                'judul'          => 'Pesanan Dibatalkan Otomatis',
                'pesan'          => $pesanPelanggan,
                'jenis'          => 'pesanan_batal',
                'is_peringatan'  => false,
                'referensi_tipe' => 'pesanan',
                'referensi_id'   => $pesanan->id,
            ]);
        }

        if ($pesanan->id_mitra) {
            Notifikasi::kirimKeMitra(
                (int) $pesanan->id_mitra,
                'pesanan_batal',
                'Pesanan Dibatalkan Sistem',
                "Pesanan #{$pesanan->kode} dibatalkan otomatis ({$alasan}).",
                'pesanan_dibatalkan',
                'pesanan',
                $pesanan->id
            );
        }
    }
}
