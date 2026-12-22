<?php

namespace App\Services;

use Carbon\Carbon;
use Dompdf\Dompdf;
use Dompdf\Options;

class EksporLaporanPdf
{
    public function __construct(
        private readonly LaporanStatistikService $laporanService
    ) {}

    /**
     * Membuat konten PDF laporan transaksi sesuai filter periode aktif (tanpa menyimpan permanen di server).
     */
    public function buatPdf(Carbon $mulai, Carbon $akhir): array
    {
        $ringkasan     = $this->laporanService->ambilRingkasan($mulai, $akhir);
        $statusPesanan = $this->laporanService->ambilStatusPesanan($mulai, $akhir);
        $totalSemua    = $this->laporanService->ambilTotalSemuaStatus($mulai, $akhir);
        $cursor        = $this->laporanService->queryLaporanTransaksi($mulai, $akhir)->cursor();

        $periodeTeks = sprintf(
            'Periode: %s s.d. %s',
            $mulai->copy()->timezone('Asia/Jakarta')->locale('id')->translatedFormat('d M Y'),
            $akhir->copy()->timezone('Asia/Jakarta')->locale('id')->translatedFormat('d M Y')
        );

        $html = view('pages.admin.bagian.ekspor_pdf', [
            'periodeTeks'   => $periodeTeks,
            'ringkasan'     => $ringkasan,
            'statusPesanan' => $statusPesanan,
            'totalSemua'    => $totalSemua,
            'transaksi'     => $cursor,
        ])->render();

        $options = new Options();
        $options->set('defaultFont', 'Helvetica');
        $options->set('isRemoteEnabled', false);

        $dompdf = new Dompdf($options);
        $dompdf->loadHtml($html, 'UTF-8');
        $dompdf->setPaper('A4', 'landscape');
        $dompdf->render();

        $konten = $dompdf->output();
        unset($dompdf, $html);

        $namaFile = sprintf(
            'laporan-transaksi-lastbite-%s-sd-%s.pdf',
            $mulai->format('Ymd'),
            $akhir->format('Ymd')
        );

        return [
            'konten'   => $konten,
            'namaFile' => $namaFile,
        ];
    }
}
