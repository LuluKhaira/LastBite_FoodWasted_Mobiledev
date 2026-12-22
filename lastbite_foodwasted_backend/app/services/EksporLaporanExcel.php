<?php

namespace App\Services;

use Carbon\Carbon;
use PhpOffice\PhpSpreadsheet\Cell\DataType;
use PhpOffice\PhpSpreadsheet\Shared\Date as ExcelDate;
use PhpOffice\PhpSpreadsheet\Spreadsheet;
use PhpOffice\PhpSpreadsheet\Style\Alignment;
use PhpOffice\PhpSpreadsheet\Style\Border;
use PhpOffice\PhpSpreadsheet\Style\Fill;
use PhpOffice\PhpSpreadsheet\Worksheet\PageSetup;
use PhpOffice\PhpSpreadsheet\Worksheet\Worksheet;
use PhpOffice\PhpSpreadsheet\Writer\Xlsx;

class EksporLaporanExcel
{
    private const WARNA_HIJAU       = '2E5E2A';
    private const WARNA_BORDER      = 'BFBFBF';
    private const WARNA_GENAP       = 'F2F2F2';
    private const WARNA_TOTAL       = 'E2F0D9';
    private const FORMAT_RUPIAH     = '"Rp "#,##0';
    private const FORMAT_ANGKA      = '#,##0';
    private const FORMAT_TANGGAL    = 'dd/mm/yyyy hh:mm';

    public function __construct(
        private readonly LaporanStatistikService $laporanService
    ) {}

    /**
     * Membuat file Excel (.xlsx) di direktori sementara, mengembalikan path + nama file unduhan.
     * Pemanggil wajib menghapus file sementara setelah response dikirim (deleteFileAfterSend).
     */
    public function buatFile(Carbon $mulai, Carbon $akhir): array
    {
        $ringkasan     = $this->laporanService->ambilRingkasan($mulai, $akhir);
        $statusPesanan = $this->laporanService->ambilStatusPesanan($mulai, $akhir);
        $totalSemua    = $this->laporanService->ambilTotalSemuaStatus($mulai, $akhir);

        $spreadsheet = new Spreadsheet();
        $spreadsheet->getDefaultStyle()->getFont()->setName('Arial')->setSize(10);

        $sheet = $spreadsheet->getActiveSheet();
        $sheet->setTitle('Laporan Transaksi');
        $sheet->setShowGridLines(false);

        $baris = $this->tulisHeaderLaporan($sheet, $mulai, $akhir);
        $baris = $this->tulisBlokRingkasan($sheet, $baris, $ringkasan);
        $baris = $this->tulisBlokStatusPesanan($sheet, $baris + 1, $statusPesanan);
        $this->tulisTabelDetail($sheet, $baris + 1, $mulai, $akhir, $ringkasan, $totalSemua);

        $this->aturLebarKolom($sheet);

        $namaFile = sprintf(
            'laporan-transaksi-lastbite-%s-sd-%s.xlsx',
            $mulai->format('Ymd'),
            $akhir->format('Ymd')
        );

        $tmpBase = tempnam(sys_get_temp_dir(), 'lb_xlsx_');
        $tmpPath = $tmpBase . '.xlsx';
        @unlink($tmpBase);

        $writer = new Xlsx($spreadsheet);
        $writer->save($tmpPath);

        $spreadsheet->disconnectWorksheets();
        unset($writer, $spreadsheet);

        return [
            'path'     => $tmpPath,
            'namaFile' => $namaFile,
        ];
    }

    private function tulisHeaderLaporan(Worksheet $sheet, Carbon $mulai, Carbon $akhir): int
    {
        $periodeTeks = sprintf(
            'Periode: %s s.d. %s',
            $mulai->copy()->timezone('Asia/Jakarta')->locale('id')->translatedFormat('d M Y'),
            $akhir->copy()->timezone('Asia/Jakarta')->locale('id')->translatedFormat('d M Y')
        );

        $sheet->setCellValueExplicit('A1', 'Laporan Transaksi Lastbite', DataType::TYPE_STRING);
        $sheet->getStyle('A1')->applyFromArray([
            'font' => [
                'bold'  => true,
                'size'  => 16,
                'color' => ['rgb' => self::WARNA_HIJAU],
            ],
        ]);
        $sheet->getRowDimension(1)->setRowHeight(24);

        $sheet->setCellValueExplicit('A2', $periodeTeks, DataType::TYPE_STRING);
        $sheet->getStyle('A2')->applyFromArray([
            'font' => ['bold' => true, 'size' => 10, 'color' => ['rgb' => '1F2937']],
        ]);

        $sheet->setCellValueExplicit(
            'A3',
            'Total, biaya admin, dan porsi di ringkasan hanya menghitung pesanan berstatus Selesai.',
            DataType::TYPE_STRING
        );
        $sheet->getStyle('A3')->applyFromArray([
            'font' => ['italic' => true, 'size' => 9, 'color' => ['rgb' => '4B5563']],
        ]);

        return 5;
    }

    private function tulisBlokRingkasan(Worksheet $sheet, int $barisAwal, array $ringkasan): int
    {
        $sheet->setCellValueExplicit("A{$barisAwal}", 'RINGKASAN', DataType::TYPE_STRING);
        $sheet->mergeCells("A{$barisAwal}:D{$barisAwal}");
        $sheet->getStyle("A{$barisAwal}:D{$barisAwal}")->applyFromArray($this->gayaHeaderBlok());
        $sheet->getRowDimension($barisAwal)->setRowHeight(22);

        $barisData = [
            ['Total Transaksi (Rp)', (int) round((float) $ringkasan['totalTransaksi']), self::FORMAT_RUPIAH],
            ['Pendapatan Biaya Admin (Rp)', (int) round((float) $ringkasan['pendapatanBiayaAdmin']), self::FORMAT_RUPIAH],
            ['Jumlah Pesanan Selesai', (int) $ringkasan['jumlahPesananSelesai'], self::FORMAT_ANGKA],
            ['Porsi Terjual', (int) $ringkasan['porsiTerjual'], self::FORMAT_ANGKA],
            [
                'Rata-rata Biaya Admin per Pesanan (Rp)',
                $ringkasan['jumlahPesananSelesai'] > 0 ? (int) round((float) $ringkasan['rataBiayaAdmin']) : 0,
                self::FORMAT_RUPIAH,
            ],
        ];

        return $this->tulisBarisKeyVal($sheet, $barisAwal + 1, $barisData);
    }

    private function tulisBlokStatusPesanan(Worksheet $sheet, int $barisAwal, array $statusPesanan): int
    {
        $sheet->setCellValueExplicit("A{$barisAwal}", 'STATUS PESANAN', DataType::TYPE_STRING);
        $sheet->mergeCells("A{$barisAwal}:D{$barisAwal}");
        $sheet->getStyle("A{$barisAwal}:D{$barisAwal}")->applyFromArray($this->gayaHeaderBlok());
        $sheet->getRowDimension($barisAwal)->setRowHeight(22);

        $barisData = [
            ['Selesai', (int) ($statusPesanan['selesai'] ?? 0), self::FORMAT_ANGKA],
            ['Diproses / Menunggu', (int) ($statusPesanan['diproses'] ?? 0), self::FORMAT_ANGKA],
            ['Tidak diambil (Hangus)', (int) ($statusPesanan['tidakDiambil'] ?? 0), self::FORMAT_ANGKA],
            ['Dibatalkan', (int) ($statusPesanan['dibatalkan'] ?? 0), self::FORMAT_ANGKA],
        ];

        foreach (($statusPesanan['statusLainnya'] ?? []) as $lain) {
            $barisData[] = [
                (string) $lain['label'],
                (int) $lain['jumlah'],
                self::FORMAT_ANGKA,
            ];
        }

        return $this->tulisBarisKeyVal($sheet, $barisAwal + 1, $barisData);
    }

    private function tulisBarisKeyVal(Worksheet $sheet, int $mulaiBaris, array $items): int
    {
        $baris = $mulaiBaris;
        foreach ($items as [$label, $nilai, $format]) {
            $sheet->setCellValueExplicit("A{$baris}", $label, DataType::TYPE_STRING);
            $sheet->mergeCells("A{$baris}:C{$baris}");
            $sheet->setCellValue("D{$baris}", $nilai);
            $sheet->getStyle("D{$baris}")->getNumberFormat()->setFormatCode($format);
            $baris++;
        }

        $akhir = $baris - 1;
        if ($akhir >= $mulaiBaris) {
            $sheet->getStyle("A{$mulaiBaris}:D{$akhir}")->applyFromArray([
                'borders' => [
                    'bottom' => [
                        'borderStyle' => Border::BORDER_THIN,
                        'color'       => ['rgb' => self::WARNA_BORDER],
                    ],
                ],
                'alignment' => [
                    'vertical' => Alignment::VERTICAL_CENTER,
                ],
            ]);
            $sheet->getStyle("D{$mulaiBaris}:D{$akhir}")->applyFromArray([
                'font'      => ['bold' => true],
                'alignment' => ['horizontal' => Alignment::HORIZONTAL_RIGHT],
            ]);
        }

        return $baris;
    }

    private function tulisTabelDetail(
        Worksheet $sheet,
        int $barisJudul,
        Carbon $mulai,
        Carbon $akhir,
        array $ringkasan,
        array $totalSemua
    ): void {
        $sheet->setCellValueExplicit("A{$barisJudul}", 'DETAIL TRANSAKSI', DataType::TYPE_STRING);
        $sheet->getStyle("A{$barisJudul}")->applyFromArray([
            'font' => [
                'bold'  => true,
                'size'  => 11,
                'color' => ['rgb' => self::WARNA_HIJAU],
            ],
        ]);

        $barisHeader = $barisJudul + 1;
        $kolomHeaders = [
            'A' => 'ID Pesanan',
            'B' => 'Tanggal',
            'C' => 'Mitra',
            'D' => 'Produk',
            'E' => 'Kategori',
            'F' => 'Porsi',
            'G' => 'Total (Rp)',
            'H' => 'Biaya Admin (Rp)',
            'I' => 'Status',
        ];

        foreach ($kolomHeaders as $kol => $teks) {
            $sheet->setCellValueExplicit("{$kol}{$barisHeader}", $teks, DataType::TYPE_STRING);
        }

        $sheet->getStyle("A{$barisHeader}:I{$barisHeader}")->applyFromArray([
            'font' => [
                'bold'  => true,
                'color' => ['rgb' => 'FFFFFF'],
            ],
            'fill' => [
                'fillType'   => Fill::FILL_SOLID,
                'startColor' => ['rgb' => self::WARNA_HIJAU],
            ],
            'alignment' => [
                'horizontal' => Alignment::HORIZONTAL_CENTER,
                'vertical'   => Alignment::VERTICAL_CENTER,
            ],
        ]);
        $sheet->getRowDimension($barisHeader)->setRowHeight(26);

        $barisAwalData = $barisHeader + 1;
        $baris = $barisAwalData;
        $statusKelompokPerBaris = [];

        $query = $this->laporanService->queryLaporanTransaksi($mulai, $akhir);

        foreach ($query->cursor() as $row) {
            $statusInfo = LaporanStatistikService::infoStatus((string) $row->status);

            $sheet->setCellValueExplicit("A{$baris}", $this->amanTeks((string) $row->kode), DataType::TYPE_STRING);

            if ($row->created_at) {
                $dt = Carbon::parse($row->created_at)->timezone('Asia/Jakarta');
                $sheet->setCellValue("B{$baris}", ExcelDate::PHPToExcel($dt));
            } else {
                $sheet->setCellValueExplicit("B{$baris}", '-', DataType::TYPE_STRING);
            }

            $sheet->setCellValueExplicit("C{$baris}", $this->amanTeks((string) $row->nama_mitra), DataType::TYPE_STRING);
            $sheet->setCellValueExplicit("D{$baris}", $this->amanTeks((string) $row->produk), DataType::TYPE_STRING);
            $sheet->setCellValueExplicit("E{$baris}", $this->amanTeks((string) $row->nama_kategori), DataType::TYPE_STRING);
            $sheet->setCellValue("F{$baris}", (int) $row->qty);
            $sheet->setCellValue("G{$baris}", (int) round((float) $row->total));
            $sheet->setCellValue("H{$baris}", (int) round((float) $row->biaya_layanan));
            $sheet->setCellValueExplicit("I{$baris}", $statusInfo['label'], DataType::TYPE_STRING);

            $statusKelompokPerBaris[$baris] = $statusInfo['kelompok'];
            $baris++;
        }

        $barisAkhirData = $baris - 1;

        if ($barisAkhirData < $barisAwalData) {
            // Kondisi filter kosong
            $sheet->setCellValueExplicit("A{$barisAwalData}", 'Belum ada transaksi pada periode ini', DataType::TYPE_STRING);
            $sheet->mergeCells("A{$barisAwalData}:I{$barisAwalData}");
            $sheet->getStyle("A{$barisAwalData}:I{$barisAwalData}")->applyFromArray([
                'font'      => ['italic' => true, 'color' => ['rgb' => '4B5563']],
                'alignment' => [
                    'horizontal' => Alignment::HORIZONTAL_CENTER,
                    'vertical'   => Alignment::VERTICAL_CENTER,
                ],
                'borders' => $this->semuaBorderTipis(),
            ]);
            $sheet->getRowDimension($barisAwalData)->setRowHeight(24);
            $barisAutoFilterAkhir = $barisHeader;
        } else {
            // Style per rentang kolom untuk efisiensi memori dan kecepatan pada ribuan baris
            $sheet->getStyle("A{$barisAwalData}:I{$barisAkhirData}")->applyFromArray([
                'borders'   => $this->semuaBorderTipis(),
                'alignment' => ['vertical' => Alignment::VERTICAL_CENTER],
            ]);

            $sheet->getStyle("B{$barisAwalData}:B{$barisAkhirData}")
                ->getNumberFormat()->setFormatCode(self::FORMAT_TANGGAL);
            $sheet->getStyle("B{$barisAwalData}:B{$barisAkhirData}")
                ->getAlignment()->setHorizontal(Alignment::HORIZONTAL_CENTER);

            $sheet->getStyle("D{$barisAwalData}:D{$barisAkhirData}")
                ->getAlignment()->setWrapText(true);

            $sheet->getStyle("F{$barisAwalData}:F{$barisAkhirData}")->applyFromArray([
                'alignment' => ['horizontal' => Alignment::HORIZONTAL_CENTER],
            ]);
            $sheet->getStyle("F{$barisAwalData}:F{$barisAkhirData}")
                ->getNumberFormat()->setFormatCode(self::FORMAT_ANGKA);

            $sheet->getStyle("G{$barisAwalData}:H{$barisAkhirData}")
                ->getNumberFormat()->setFormatCode(self::FORMAT_RUPIAH);
            $sheet->getStyle("G{$barisAwalData}:H{$barisAkhirData}")
                ->getAlignment()->setHorizontal(Alignment::HORIZONTAL_RIGHT);

            $sheet->getStyle("I{$barisAwalData}:I{$barisAkhirData}")
                ->getAlignment()->setHorizontal(Alignment::HORIZONTAL_CENTER);

            // Zebra striping baris genap (A..H) + warna status kolom I
            $gayaGenap = [
                'fill' => [
                    'fillType'   => Fill::FILL_SOLID,
                    'startColor' => ['rgb' => self::WARNA_GENAP],
                ],
            ];
            $gayaStatus = [
                'selesai' => [
                    'fill' => ['fillType' => Fill::FILL_SOLID, 'startColor' => ['rgb' => 'C6EFCE']],
                    'font' => ['bold' => true, 'color' => ['rgb' => '006100']],
                ],
                'diproses' => [
                    'fill' => ['fillType' => Fill::FILL_SOLID, 'startColor' => ['rgb' => 'FFEB9C']],
                    'font' => ['bold' => true, 'color' => ['rgb' => '9C5700']],
                ],
                'dibatalkan' => [
                    'fill' => ['fillType' => Fill::FILL_SOLID, 'startColor' => ['rgb' => 'FFC7CE']],
                    'font' => ['bold' => true, 'color' => ['rgb' => '9C0006']],
                ],
                'netral' => [
                    'fill' => ['fillType' => Fill::FILL_SOLID, 'startColor' => ['rgb' => 'E5E7EB']],
                    'font' => ['bold' => true, 'color' => ['rgb' => '374151']],
                ],
            ];

            $urutanBaris = 0;
            foreach ($statusKelompokPerBaris as $r => $kelompok) {
                $urutanBaris++;
                if ($urutanBaris % 2 === 0) {
                    $sheet->getStyle("A{$r}:H{$r}")->applyFromArray($gayaGenap);
                }
                $kunciGaya = array_key_exists($kelompok, $gayaStatus) ? $kelompok : 'netral';
                $sheet->getStyle("I{$r}")->applyFromArray($gayaStatus[$kunciGaya]);
            }

            // Dua baris total di bawah tabel (nilai dari agregasi SQL, bukan loop PHP)
            $barisTotalSemua   = $barisAkhirData + 1;
            $barisTotalSelesai = $barisAkhirData + 2;

            $sheet->setCellValueExplicit("A{$barisTotalSemua}", 'Total semua status', DataType::TYPE_STRING);
            $sheet->mergeCells("A{$barisTotalSemua}:E{$barisTotalSemua}");
            $sheet->setCellValue("F{$barisTotalSemua}", (int) ($totalSemua['porsi'] ?? 0));
            $sheet->setCellValue("G{$barisTotalSemua}", (int) round((float) ($totalSemua['totalTransaksi'] ?? 0)));
            $sheet->setCellValue("H{$barisTotalSemua}", (int) round((float) ($totalSemua['biayaAdmin'] ?? 0)));

            $sheet->setCellValueExplicit("A{$barisTotalSelesai}", 'Total pesanan Selesai', DataType::TYPE_STRING);
            $sheet->mergeCells("A{$barisTotalSelesai}:E{$barisTotalSelesai}");
            $sheet->setCellValue("F{$barisTotalSelesai}", (int) ($ringkasan['porsiTerjual'] ?? 0));
            $sheet->setCellValue("G{$barisTotalSelesai}", (int) round((float) ($ringkasan['totalTransaksi'] ?? 0)));
            $sheet->setCellValue("H{$barisTotalSelesai}", (int) round((float) ($ringkasan['pendapatanBiayaAdmin'] ?? 0)));

            $sheet->getStyle("A{$barisTotalSemua}:I{$barisTotalSelesai}")->applyFromArray([
                'font' => ['bold' => true],
                'fill' => [
                    'fillType'   => Fill::FILL_SOLID,
                    'startColor' => ['rgb' => self::WARNA_TOTAL],
                ],
                'borders'   => $this->semuaBorderTipis(),
                'alignment' => ['vertical' => Alignment::VERTICAL_CENTER],
            ]);
            $sheet->getStyle("F{$barisTotalSemua}:F{$barisTotalSelesai}")->applyFromArray([
                'alignment' => ['horizontal' => Alignment::HORIZONTAL_CENTER],
            ]);
            $sheet->getStyle("F{$barisTotalSemua}:F{$barisTotalSelesai}")
                ->getNumberFormat()->setFormatCode(self::FORMAT_ANGKA);
            $sheet->getStyle("G{$barisTotalSemua}:H{$barisTotalSelesai}")
                ->getNumberFormat()->setFormatCode(self::FORMAT_RUPIAH);
            $sheet->getStyle("G{$barisTotalSemua}:H{$barisTotalSelesai}")
                ->getAlignment()->setHorizontal(Alignment::HORIZONTAL_RIGHT);

            $sheet->getRowDimension($barisTotalSemua)->setRowHeight(21);
            $sheet->getRowDimension($barisTotalSelesai)->setRowHeight(21);

            $barisAutoFilterAkhir = $barisAkhirData;
        }

        $sheet->freezePane('A' . ($barisHeader + 1));
        $sheet->setAutoFilter("A{$barisHeader}:I{$barisAutoFilterAkhir}");

        $pageSetup = $sheet->getPageSetup();
        $pageSetup->setOrientation(PageSetup::ORIENTATION_LANDSCAPE);
        $pageSetup->setFitToPage(true);
        $pageSetup->setFitToWidth(1);
        $pageSetup->setFitToHeight(0);
        $pageSetup->setRowsToRepeatAtTopByStartAndEnd($barisHeader, $barisHeader);
    }

    private function aturLebarKolom(Worksheet $sheet): void
    {
        $lebar = [
            'A' => 18,
            'B' => 18,
            'C' => 18,
            'D' => 32,
            'E' => 18,
            'F' => 9,
            'G' => 16,
            'H' => 16,
            'I' => 13,
        ];

        foreach ($lebar as $kol => $ukuran) {
            $sheet->getColumnDimension($kol)->setWidth($ukuran);
        }
    }

    private function gayaHeaderBlok(): array
    {
        return [
            'font' => [
                'bold'  => true,
                'color' => ['rgb' => 'FFFFFF'],
            ],
            'fill' => [
                'fillType'   => Fill::FILL_SOLID,
                'startColor' => ['rgb' => self::WARNA_HIJAU],
            ],
            'alignment' => [
                'vertical' => Alignment::VERTICAL_CENTER,
            ],
        ];
    }

    private function semuaBorderTipis(): array
    {
        return [
            'allBorders' => [
                'borderStyle' => Border::BORDER_THIN,
                'color'       => ['rgb' => self::WARNA_BORDER],
            ],
        ];
    }

    /**
     * Cegah formula injection Excel pada nilai teks dari database.
     */
    private function amanTeks(string $nilai): string
    {
        if ($nilai !== '' && in_array($nilai[0], ['=', '+', '-', '@', "\t", "\r"], true)) {
            return "'" . $nilai;
        }
        return $nilai;
    }
}
