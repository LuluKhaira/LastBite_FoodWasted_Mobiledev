<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Services\LaporanStatistikService;
use Carbon\Carbon;
use Illuminate\Http\Request;

class LaporanController extends Controller
{
    public function __construct(
        private readonly LaporanStatistikService $laporanService
    ) {}

    /**
     * Ekspor data tabel laporan transaksi ke format CSV sesuai filter periode aktif.
     */
    public function eksporCsv(Request $request)
    {
        $filter = $this->laporanService->siapkanPeriode($request);

        if (! $filter['valid']) {
            return redirect()
                ->route('admin.dashboard', $request->only(['periode', 'dari', 'sampai']))
                ->withErrors(['periode' => $filter['pesanError']]);
        }

        $namaFile = sprintf(
            'laporan-transaksi-lastbite-%s-sd-%s.csv',
            $filter['mulai']->format('Ymd'),
            $filter['akhir']->format('Ymd')
        );

        $query = $this->laporanService->queryLaporanTransaksi(
            $filter['mulai'],
            $filter['akhir']
        );

        return response()->streamDownload(function () use ($query) {
            $out = fopen('php://output', 'w');
            // UTF-8 BOM agar Excel membaca karakter Indonesia dengan benar.
            fwrite($out, "\xEF\xBB\xBF");

            fputcsv($out, [
                'ID Pesanan',
                'Tanggal',
                'Mitra',
                'Produk',
                'Kategori',
                'Porsi',
                'Total (Rp)',
                'Biaya Admin (Rp)',
                'Status',
            ]);

            foreach ($query->cursor() as $row) {
                $statusInfo = LaporanStatistikService::infoStatus((string) $row->status);
                $tanggal = $row->created_at
                    ? Carbon::parse($row->created_at)->timezone('Asia/Jakarta')->format('Y-m-d H:i')
                    : '-';

                fputcsv($out, [
                    $this->amanCsv((string) $row->kode),
                    $tanggal,
                    $this->amanCsv((string) $row->nama_mitra),
                    $this->amanCsv((string) $row->produk),
                    $this->amanCsv((string) $row->nama_kategori),
                    (int) $row->qty,
                    (int) $row->total,
                    (int) $row->biaya_layanan,
                    $statusInfo['label'],
                ]);
            }

            fclose($out);
        }, $namaFile, [
            'Content-Type' => 'text/csv; charset=UTF-8',
        ]);
    }

    /**
     * Cegah CSV formula injection pada sel teks.
     */
    private function amanCsv(string $nilai): string
    {
        if ($nilai !== '' && in_array($nilai[0], ['=', '+', '-', '@', "\t", "\r"], true)) {
            return "'" . $nilai;
        }
        return $nilai;
    }
}
