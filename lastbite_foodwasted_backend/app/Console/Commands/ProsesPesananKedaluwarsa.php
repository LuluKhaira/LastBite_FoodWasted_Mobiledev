<?php

namespace App\Console\Commands;

use App\Models\Pesanan;
use App\Services\PembatalanPesananService;
use App\Services\PembayaranRefundService;
use Illuminate\Console\Command;

class ProsesPesananKedaluwarsa extends Command
{
    protected $signature = 'pesanan:proses-kedaluwarsa';

    protected $description = 'Membatalkan pesanan menunggu lewat batas_respons dan pesanan diproses lewat batas siap (plus retry refund)';

    public function handle(): int
    {
        $sekarang = now('Asia/Jakarta');

        // 1. Batalkan otomatis pesanan menunggu konfirmasi yang melewati batas_respons
        $kandidatMenunggu = Pesanan::where('status', 'menunggu')
            ->whereNotNull('batas_respons')
            ->where('batas_respons', '<', $sekarang)
            ->where(fn ($q) => $q->where('status_bayar', 'lunas')
                ->orWhere('total', '<=', 0)
                ->orWhere('skema_harga', 'sedekah'))
            ->get();

        $jmlMenunggu = 0;
        foreach ($kandidatMenunggu as $pesanan) {
            $res = PembatalanPesananService::batalkanOtomatis(
                $pesanan,
                'tidak direspons mitra',
                "Pesanan #{$pesanan->kode} dibatalkan otomatis karena toko tidak merespons dalam batas waktu."
            );
            if ($res['ok'] ?? false) {
                $jmlMenunggu++;
            }
        }

        // 2. Batalkan otomatis pesanan diproses yang melewati batas waktu penyiapan (kompatibel MySQL & SQLite)
        $kandidatDiproses = Pesanan::where('status', 'diproses')
            ->whereNotNull('diterima_pada')
            ->where(fn ($q) => $q->where('status_bayar', 'lunas')
                ->orWhere('total', '<=', 0)
                ->orWhere('skema_harga', 'sedekah'))
            ->get()
            ->filter(function (Pesanan $p) use ($sekarang) {
                $batasSiap = $p->hitungBatasSiap();
                return $batasSiap !== null && $batasSiap->lessThan($sekarang);
            });

        $jmlDiproses = 0;
        foreach ($kandidatDiproses as $pesanan) {
            $res = PembatalanPesananService::batalkanOtomatis(
                $pesanan,
                'mitra gagal menyiapkan',
                "Pesanan #{$pesanan->kode} dibatalkan otomatis karena melewati estimasi waktu penyiapan toko."
            );
            if ($res['ok'] ?? false) {
                $jmlDiproses++;
            }
        }

        // 3. Jalankan retry / pemulihan refund (termasuk yang status refund_status='menunggu' belum berlog)
        $jmlRetry = PembayaranRefundService::cobaUlangSemuaRefund();

        $this->info("Selesai. Dibatalkan otomatis - menunggu: {$jmlMenunggu}, diproses: {$jmlDiproses}, refund diproses: {$jmlRetry}.");

        return self::SUCCESS;
    }
}
