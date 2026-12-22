<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Services\EksporLaporanExcel;
use App\Services\EksporLaporanPdf;
use App\Services\LaporanStatistikService;
use Illuminate\Http\Request;

class LaporanController extends Controller
{
    public function __construct(
        private readonly LaporanStatistikService $laporanService,
        private readonly EksporLaporanExcel $eksporExcelService,
        private readonly EksporLaporanPdf $eksporPdfService
    ) {}

    /**
     * Ekspor data tabel laporan transaksi ke format Excel (.xlsx) sesuai filter periode aktif.
     */
    public function eksporExcel(Request $request)
    {
        $filter = $this->laporanService->siapkanPeriode($request);

        if (! $filter['valid']) {
            return redirect()
                ->route('admin.dashboard', $request->only(['periode', 'dari', 'sampai']))
                ->withErrors(['periode' => $filter['pesanError']]);
        }

        $hasil = $this->eksporExcelService->buatFile($filter['mulai'], $filter['akhir']);

        return response()->download($hasil['path'], $hasil['namaFile'], [
            'Content-Type' => 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        ])->deleteFileAfterSend(true);
    }

    /**
     * Ekspor data tabel laporan transaksi ke format PDF sesuai filter periode aktif.
     */
    public function eksporPdf(Request $request)
    {
        $filter = $this->laporanService->siapkanPeriode($request);

        if (! $filter['valid']) {
            return redirect()
                ->route('admin.dashboard', $request->only(['periode', 'dari', 'sampai']))
                ->withErrors(['periode' => $filter['pesanError']]);
        }

        $hasil = $this->eksporPdfService->buatPdf($filter['mulai'], $filter['akhir']);

        return response()->streamDownload(function () use ($hasil) {
            echo $hasil['konten'];
        }, $hasil['namaFile'], [
            'Content-Type' => 'application/pdf',
        ]);
    }
}
