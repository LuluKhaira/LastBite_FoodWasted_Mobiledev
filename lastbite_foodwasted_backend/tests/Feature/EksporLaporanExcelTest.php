<?php

namespace Tests\Feature;

use App\Services\LaporanStatistikService;
use Carbon\Carbon;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Route;
use Illuminate\Support\Facades\Schema;
use PhpOffice\PhpSpreadsheet\Cell\DataType;
use PhpOffice\PhpSpreadsheet\IOFactory;
use PhpOffice\PhpSpreadsheet\Shared\Date as ExcelDate;
use PhpOffice\PhpSpreadsheet\Worksheet\PageSetup;
use Tests\TestCase;

class EksporLaporanExcelTest extends TestCase
{
    protected function setUp(): void
    {
        parent::setUp();

        Schema::dropIfExists('pesanans');
        Schema::dropIfExists('produks');
        Schema::dropIfExists('kategoris');
        Schema::dropIfExists('mitras');
        Schema::dropIfExists('admins');

        Schema::create('admins', function (Blueprint $table) {
            $table->id();
            $table->string('name')->default('Admin');
            $table->string('email')->unique();
            $table->string('password')->nullable();
            $table->timestamps();
        });

        Schema::create('mitras', function (Blueprint $table) {
            $table->bigIncrements('id_mitra');
            $table->string('nama_usaha')->default('');
            $table->string('alamat')->nullable();
            $table->string('foto_profil')->nullable();
            $table->string('status_verifikasi')->default('disetujui');
            $table->timestamps();
        });

        Schema::create('kategoris', function (Blueprint $table) {
            $table->id();
            $table->string('nama');
            $table->string('tipe')->default('dimakan');
            $table->timestamps();
        });

        Schema::create('produks', function (Blueprint $table) {
            $table->id();
            $table->unsignedBigInteger('id_mitra')->nullable();
            $table->unsignedBigInteger('kategori_id')->nullable();
            $table->string('nama')->nullable();
            $table->string('tipe')->nullable();
            $table->string('kategori')->nullable();
            $table->timestamps();
        });

        Schema::create('pesanans', function (Blueprint $table) {
            $table->id();
            $table->string('kode')->unique();
            $table->unsignedBigInteger('user_id')->nullable();
            $table->unsignedBigInteger('produk_id')->nullable();
            $table->unsignedBigInteger('id_mitra')->nullable();
            $table->string('penjual')->default('');
            $table->string('produk')->default('');
            $table->unsignedInteger('qty')->default(1);
            $table->unsignedInteger('harga_satuan')->default(0);
            $table->unsignedInteger('harga_asli_satuan')->default(0);
            $table->unsignedInteger('biaya_layanan')->default(2000);
            $table->unsignedInteger('total')->default(0);
            $table->string('status')->default('menunggu');
            $table->string('status_bayar')->default('lunas');
            $table->decimal('makanan', 8, 2)->default(1.0);
            $table->timestamps();
        });

        DB::table('admins')->insert([
            'id'    => 1,
            'name'  => 'Admin Lastbite',
            'email' => 'admin@lastbite.test',
        ]);
    }

    private function seedDataUji(): array
    {
        $sekarang = Carbon::now('Asia/Jakarta');

        DB::table('mitras')->insert([
            [
                'id_mitra'          => 1,
                'nama_usaha'        => 'Toko Roti Segar',
                'alamat'            => 'Batam Center',
                'status_verifikasi' => 'disetujui',
            ],
            [
                'id_mitra'          => 2,
                'nama_usaha'        => '=SUM(1+1)', // Uji formula injection
                'alamat'            => 'Nagoya',
                'status_verifikasi' => 'disetujui',
            ],
        ]);

        DB::table('kategoris')->insert([
            ['id' => 1, 'nama' => 'Roti & Pastry', 'tipe' => 'dimakan'],
            ['id' => 2, 'nama' => '+Olahan', 'tipe' => 'olahan_dapur'],
        ]);

        DB::table('produks')->insert([
            ['id' => 1, 'id_mitra' => 1, 'kategori_id' => 1, 'nama' => 'Paket Roti Pagi', 'tipe' => 'dimakan', 'kategori' => 'Roti & Pastry'],
            ['id' => 2, 'id_mitra' => 2, 'kategori_id' => 2, 'nama' => '@PaketSore', 'tipe' => 'olahan_dapur', 'kategori' => '+Olahan'],
        ]);

        $waktuHariIni = $sekarang->copy()->subHours(2)->format('Y-m-d H:i:s');
        $waktu3Hari   = $sekarang->copy()->subDays(3)->format('Y-m-d H:i:s');
        $waktu12Hari  = $sekarang->copy()->subDays(12)->format('Y-m-d H:i:s');
        $waktu45Hari  = $sekarang->copy()->subDays(45)->format('Y-m-d H:i:s');

        DB::table('pesanans')->insert([
            [
                'kode'          => 'LB-001',
                'id_mitra'      => 1,
                'produk_id'     => 1,
                'penjual'       => 'Toko Roti Segar',
                'produk'        => 'Paket Roti Pagi',
                'qty'           => 2,
                'total'         => 32000,
                'biaya_layanan' => 2000,
                'status'        => 'selesai',
                'created_at'    => $waktuHariIni,
                'updated_at'    => $waktuHariIni,
            ],
            [
                'kode'          => 'LB-002',
                'id_mitra'      => 1,
                'produk_id'     => 1,
                'penjual'       => 'Toko Roti Segar',
                'produk'        => 'Paket Roti Siang',
                'qty'           => 1,
                'total'         => 22000,
                'biaya_layanan' => 3000,
                'status'        => 'selesai',
                'created_at'    => $waktu3Hari,
                'updated_at'    => $waktu3Hari,
            ],
            [
                'kode'          => '-CMD',
                'id_mitra'      => 2,
                'produk_id'     => 2,
                'penjual'       => '=SUM(1+1)',
                'produk'        => '@PaketSore',
                'qty'           => 1,
                'total'         => 15000,
                'biaya_layanan' => 2000,
                'status'        => 'menunggu',
                'created_at'    => $waktu3Hari,
                'updated_at'    => $waktu3Hari,
            ],
            [
                'kode'          => 'LB-004',
                'id_mitra'      => 1,
                'produk_id'     => 1,
                'penjual'       => 'Toko Roti Segar',
                'produk'        => 'Paket Diproses',
                'qty'           => 3,
                'total'         => 45000,
                'biaya_layanan' => 2000,
                'status'        => 'diproses',
                'created_at'    => $waktu3Hari,
                'updated_at'    => $waktu3Hari,
            ],
            [
                'kode'          => 'LB-005',
                'id_mitra'      => 1,
                'produk_id'     => 1,
                'penjual'       => 'Toko Roti Segar',
                'produk'        => 'Paket Siap',
                'qty'           => 1,
                'total'         => 18000,
                'biaya_layanan' => 2000,
                'status'        => 'siap',
                'created_at'    => $waktu12Hari,
                'updated_at'    => $waktu12Hari,
            ],
            [
                'kode'          => 'LB-006',
                'id_mitra'      => 1,
                'produk_id'     => 1,
                'penjual'       => 'Toko Roti Segar',
                'produk'        => 'Paket Tidak Diambil',
                'qty'           => 2,
                'total'         => 26000,
                'biaya_layanan' => 2000,
                'status'        => 'tidak_diambil',
                'created_at'    => $waktu12Hari,
                'updated_at'    => $waktu12Hari,
            ],
            [
                'kode'          => 'LB-007',
                'id_mitra'      => 1,
                'produk_id'     => 1,
                'penjual'       => 'Toko Roti Segar',
                'produk'        => 'Paket Batal',
                'qty'           => 1,
                'total'         => 12000,
                'biaya_layanan' => 2000,
                'status'        => 'dibatalkan',
                'created_at'    => $waktu12Hari,
                'updated_at'    => $waktu12Hari,
            ],
            [
                'kode'          => 'LB-008',
                'id_mitra'      => 1,
                'produk_id'     => 1,
                'penjual'       => 'Toko Roti Segar',
                'produk'        => 'Paket Status Lain',
                'qty'           => 1,
                'total'         => 11000,
                'biaya_layanan' => 1000,
                'status'        => 'investigasi_khusus',
                'created_at'    => $waktu12Hari,
                'updated_at'    => $waktu12Hari,
            ],
            [
                'kode'          => 'LB-OLD-009',
                'id_mitra'      => 1,
                'produk_id'     => 1,
                'penjual'       => 'Toko Roti Segar',
                'produk'        => 'Paket Lama 45 Hari',
                'qty'           => 4,
                'total'         => 80000,
                'biaya_layanan' => 4000,
                'status'        => 'selesai',
                'created_at'    => $waktu45Hari,
                'updated_at'    => $waktu45Hari,
            ],
        ]);

        return ['waktuHariIni' => $waktuHariIni];
    }

    private function bacaSpreadsheetDariResponse($response)
    {
        $binary = $response->baseResponse->getFile();
        $spreadsheet = IOFactory::load($binary->getPathname());
        $binary->getPathname();
        @unlink($binary->getPathname());
        return $spreadsheet;
    }

    public function test_skenario_1_dan_5_dan_6_konsistensi_angka_kelompok_status_dan_layout_excel(): void
    {
        $meta = $this->seedDataUji();

        $res = $this->withSession(['admin_id' => 1])
            ->get('/admin/laporan/ekspor-excel');

        $res->assertOk();
        $disposition = (string) $res->headers->get('content-disposition');
        $this->assertMatchesRegularExpression('/laporan-transaksi-lastbite-\d{8}-sd-\d{8}\.xlsx/', $disposition);

        $spreadsheet = $this->bacaSpreadsheetDariResponse($res);
        $sheet = $spreadsheet->getSheetByName('Laporan Transaksi');
        $this->assertNotNull($sheet);

        // Font default Arial 10
        $this->assertSame('Arial', $spreadsheet->getDefaultStyle()->getFont()->getName());
        $this->assertEquals(10, $spreadsheet->getDefaultStyle()->getFont()->getSize());

        // Header judul & catatan
        $this->assertSame('Laporan Transaksi Lastbite', $sheet->getCell('A1')->getValue());
        $this->assertSame(16, (int) $sheet->getStyle('A1')->getFont()->getSize());
        $this->assertSame('2E5E2A', $sheet->getStyle('A1')->getFont()->getColor()->getRGB());
        $this->assertStringStartsWith('Periode: ', (string) $sheet->getCell('A2')->getValue());
        $this->assertStringContainsString(' s.d. ', (string) $sheet->getCell('A2')->getValue());
        $this->assertTrue($sheet->getStyle('A3')->getFont()->getItalic());

        // Ringkasan (hanya pesanan Selesai dalam 30 hari terakhir: LB-001 + LB-002)
        $this->assertSame('RINGKASAN', $sheet->getCell('A5')->getValue());
        $this->assertSame(54000, (int) $sheet->getCell('D6')->getValue());  // 32000 + 22000
        $this->assertSame(5000, (int) $sheet->getCell('D7')->getValue());   // 2000 + 3000
        $this->assertSame(2, (int) $sheet->getCell('D8')->getValue());      // 2 selesai
        $this->assertSame(3, (int) $sheet->getCell('D9')->getValue());      // qty 2 + 1
        $this->assertSame(2500, (int) $sheet->getCell('D10')->getValue());  // rata-rata 5000/2

        // Blok STATUS PESANAN (total harus sama dengan jumlah baris detail = 8 dalam 30 hari)
        $this->assertSame('STATUS PESANAN', $sheet->getCell('A12')->getValue());
        $this->assertSame(2, (int) $sheet->getCell('D13')->getValue()); // Selesai (LB-001, LB-002)
        $this->assertSame(3, (int) $sheet->getCell('D14')->getValue()); // Diproses / Menunggu (menunggu, diproses, siap)
        $this->assertSame(1, (int) $sheet->getCell('D15')->getValue()); // Tidak diambil (Hangus)
        $this->assertSame(1, (int) $sheet->getCell('D16')->getValue()); // Dibatalkan
        $this->assertSame(1, (int) $sheet->getCell('D17')->getValue()); // Investigasi khusus
        $totalKelompok = (int) $sheet->getCell('D13')->getValue()
            + (int) $sheet->getCell('D14')->getValue()
            + (int) $sheet->getCell('D15')->getValue()
            + (int) $sheet->getCell('D16')->getValue()
            + (int) $sheet->getCell('D17')->getValue();
        $this->assertSame(8, $totalKelompok);

        // Cek identik dengan service dashboard
        $service = app(LaporanStatistikService::class);
        $filter = $service->siapkanPeriode(request());
        $dashStatus = $service->ambilStatusPesanan($filter['mulai'], $filter['akhir']);
        $this->assertSame($totalKelompok, $dashStatus['total']);

        // Detail header baris 20
        $this->assertSame('DETAIL TRANSAKSI', $sheet->getCell('A19')->getValue());
        $this->assertSame('ID Pesanan', $sheet->getCell('A20')->getValue());
        $this->assertSame('Status', $sheet->getCell('I20')->getValue());
        $this->assertEquals(26, $sheet->getRowDimension(20)->getRowHeight());
        $this->assertSame('2E5E2A', $sheet->getStyle('A20')->getFill()->getStartColor()->getRGB());

        // Data baris 21..28 (8 baris, terbaru dulu -> baris 21 adalah LB-001)
        $this->assertSame('LB-001', $sheet->getCell('A21')->getValue());
        $this->assertSame(DataType::TYPE_NUMERIC, $sheet->getCell('B21')->getDataType());
        $this->assertSame('dd/mm/yyyy hh:mm', $sheet->getStyle('B21')->getNumberFormat()->getFormatCode());
        $dtWib = Carbon::parse($meta['waktuHariIni'], 'Asia/Jakarta');
        $this->assertEqualsWithDelta(ExcelDate::PHPToExcel($dtWib), (float) $sheet->getCell('B21')->getValue(), 0.0001);

        $this->assertSame('"Rp "#,##0', $sheet->getStyle('G21')->getNumberFormat()->getFormatCode());
        $this->assertSame('"Rp "#,##0', $sheet->getStyle('H21')->getNumberFormat()->getFormatCode());
        $this->assertTrue($sheet->getStyle('D21')->getAlignment()->getWrapText());

        // Warna status & zebra baris genap (baris 22 adalah baris genap ke-2)
        $this->assertSame('F2F2F2', $sheet->getStyle('A22')->getFill()->getStartColor()->getRGB());
        $this->assertSame('Selesai', $sheet->getCell('I21')->getValue());
        $this->assertSame('C6EFCE', $sheet->getStyle('I21')->getFill()->getStartColor()->getRGB());
        $this->assertSame('006100', $sheet->getStyle('I21')->getFont()->getColor()->getRGB());

        // Baris 29 & 30 adalah dua baris total
        $this->assertSame('Total semua status', $sheet->getCell('A29')->getValue());
        $this->assertSame(12, (int) $sheet->getCell('F29')->getValue());     // 2+1+1+3+1+2+1+1
        $this->assertSame(181000, (int) $sheet->getCell('G29')->getValue()); // 32+22+15+45+18+26+12+11
        $this->assertSame(16000, (int) $sheet->getCell('H29')->getValue());  // 2+3+2+2+2+2+2+1

        $this->assertSame('Total pesanan Selesai', $sheet->getCell('A30')->getValue());
        $this->assertSame(3, (int) $sheet->getCell('F30')->getValue());
        $this->assertSame(54000, (int) $sheet->getCell('G30')->getValue());
        $this->assertSame(5000, (int) $sheet->getCell('H30')->getValue());
        $this->assertSame('E2F0D9', $sheet->getStyle('A29')->getFill()->getStartColor()->getRGB());

        // Lebar kolom, freeze pane, autofilter, gridlines, page setup
        $this->assertEquals(18, $sheet->getColumnDimension('A')->getWidth());
        $this->assertEquals(32, $sheet->getColumnDimension('D')->getWidth());
        $this->assertEquals(9, $sheet->getColumnDimension('F')->getWidth());
        $this->assertEquals(13, $sheet->getColumnDimension('I')->getWidth());
        $this->assertFalse($sheet->getShowGridLines());
        $this->assertSame('A21', $sheet->getFreezePane());
        $this->assertSame('A20:I28', $sheet->getAutoFilter()->getRange());
        $this->assertSame(PageSetup::ORIENTATION_LANDSCAPE, $sheet->getPageSetup()->getOrientation());
        $this->assertTrue($sheet->getPageSetup()->getFitToPage());
        $this->assertSame(1, $sheet->getPageSetup()->getFitToWidth());
        $this->assertSame([20, 20], $sheet->getPageSetup()->getRowsToRepeatAtTop());

        $emptyPdf = $this->withSession(['admin_id' => 1])
            ->get('/admin/laporan/ekspor-pdf?periode=custom&dari=2020-01-01&sampai=2020-01-31');
        $emptyPdf->assertOk();
        $this->assertStringContainsString('application/pdf', (string) $emptyPdf->headers->get('content-type'));
        $this->assertStringStartsWith('%PDF-', $emptyPdf->streamedContent());

        $spreadsheet->disconnectWorksheets();
    }

    public function test_skenario_2_filter_periode_dan_nama_file(): void
    {
        $this->seedDataUji();

        $res90 = $this->withSession(['admin_id' => 1])
            ->get('/admin/laporan/ekspor-excel?periode=90hari');
        $res90->assertOk();
        $spreadsheet90 = $this->bacaSpreadsheetDariResponse($res90);
        $sheet90 = $spreadsheet90->getSheetByName('Laporan Transaksi');
        $this->assertSame(3, (int) $sheet90->getCell('D8')->getValue()); // termasuk LB-OLD-009
        $spreadsheet90->disconnectWorksheets();

        $resCustom = $this->withSession(['admin_id' => 1])
            ->get('/admin/laporan/ekspor-excel?periode=custom&dari=2026-11-23&sampai=2026-12-22');
        $resCustom->assertOk();
        $this->assertStringContainsString(
            'laporan-transaksi-lastbite-20261123-sd-20261222.xlsx',
            (string) $resCustom->headers->get('content-disposition')
        );
        $spreadsheetC = $this->bacaSpreadsheetDariResponse($resCustom);
        $sheetC = $spreadsheetC->getSheetByName('Laporan Transaksi');
        $this->assertSame('Periode: 23 Nov 2026 s.d. 22 Des 2026', $sheetC->getCell('A2')->getValue());
        $spreadsheetC->disconnectWorksheets();
    }

    public function test_skenario_3_validasi_tanggal_custom_tidak_valid(): void
    {
        $res = $this->withSession(['admin_id' => 1])
            ->get('/admin/laporan/ekspor-excel?periode=custom&dari=2026-12-22&sampai=2026-11-23');

        $res->assertRedirect();
        $res->assertSessionHasErrors('periode');
    }

    public function test_skenario_4_filter_kosong_menampilkan_empty_state_tanpa_baris_total(): void
    {
        $this->seedDataUji();

        $res = $this->withSession(['admin_id' => 1])
            ->get('/admin/laporan/ekspor-excel?periode=custom&dari=2020-01-01&sampai=2020-01-31');

        $res->assertOk();
        $spreadsheet = $this->bacaSpreadsheetDariResponse($res);
        $sheet = $spreadsheet->getSheetByName('Laporan Transaksi');

        $this->assertSame(0, (int) $sheet->getCell('D6')->getValue());
        $this->assertSame(0, (int) $sheet->getCell('D10')->getValue());
        $this->assertSame('DETAIL TRANSAKSI', $sheet->getCell('A18')->getValue());
        $this->assertSame('ID Pesanan', $sheet->getCell('A19')->getValue());
        $this->assertSame('Belum ada transaksi pada periode ini', $sheet->getCell('A20')->getValue());
        $this->assertNull($sheet->getCell('A21')->getValue());

        $emptyPdf = $this->withSession(['admin_id' => 1])
            ->get('/admin/laporan/ekspor-pdf?periode=custom&dari=2020-01-01&sampai=2020-01-31');
        $emptyPdf->assertOk();
        $this->assertStringContainsString('application/pdf', (string) $emptyPdf->headers->get('content-type'));
        $this->assertStringStartsWith('%PDF-', $emptyPdf->streamedContent());

        $spreadsheet->disconnectWorksheets();
    }

    public function test_skenario_7_keamanan_auth_admin_dan_anti_formula_injection(): void
    {
        $this->seedDataUji();

        // Tanpa login admin harus redirect ke login (Excel maupun PDF)
        $guest = $this->get('/admin/laporan/ekspor-excel');
        $guest->assertRedirect(route('admin.login'));
        $this->get('/admin/laporan/ekspor-pdf')->assertRedirect(route('admin.login'));

        $invalidPdf = $this->withSession(['admin_id' => 1])
            ->get('/admin/laporan/ekspor-pdf?periode=custom&dari=2026-12-22&sampai=2026-11-23');
        $invalidPdf->assertRedirect();
        $invalidPdf->assertSessionHasErrors('periode');

        $res = $this->withSession(['admin_id' => 1])
            ->get('/admin/laporan/ekspor-excel?periode=7hari');
        $res->assertOk();
        $spreadsheet = $this->bacaSpreadsheetDariResponse($res);
        $sheet = $spreadsheet->getSheetByName('Laporan Transaksi');

        // Cari baris -CMD dan pastikan ter-prefix apostrof serta bertipe string
        $ketemu = false;
        for ($r = 20; $r <= 25; $r++) {
            if ($sheet->getCell("A{$r}")->getValue() === "'-CMD") {
                $ketemu = true;
                $this->assertSame(DataType::TYPE_STRING, $sheet->getCell("A{$r}")->getDataType());
                $this->assertSame("'=SUM(1+1)", $sheet->getCell("C{$r}")->getValue());
                $this->assertSame("'@PaketSore", $sheet->getCell("D{$r}")->getValue());
                $this->assertSame("'+Olahan", $sheet->getCell("E{$r}")->getValue());
                $this->assertSame('FFEB9C', $sheet->getStyle("I{$r}")->getFill()->getStartColor()->getRGB());
                $this->assertSame('9C5700', $sheet->getStyle("I{$r}")->getFont()->getColor()->getRGB());
            }
        }
        $this->assertTrue($ketemu);
        $emptyPdf = $this->withSession(['admin_id' => 1])
            ->get('/admin/laporan/ekspor-pdf?periode=custom&dari=2020-01-01&sampai=2020-01-31');
        $emptyPdf->assertOk();
        $this->assertStringContainsString('application/pdf', (string) $emptyPdf->headers->get('content-type'));
        $this->assertStringStartsWith('%PDF-', $emptyPdf->streamedContent());

        $spreadsheet->disconnectWorksheets();
    }

    public function test_skenario_8_dropdown_hanya_excel_dan_pdf_tanpa_sisa_csv(): void
    {
        $this->seedDataUji();

        $this->assertFalse(Route::has('admin.laporan.ekspor'));
        $this->withSession(['admin_id' => 1])
            ->get('/admin/laporan/ekspor-csv?periode=30hari')
            ->assertNotFound();

        $dash = $this->withSession(['admin_id' => 1])
            ->get('/admin?periode=30hari');
        $dash->assertOk();
        $dash->assertSee('Excel (.xlsx)');
        $dash->assertSee('PDF');
        $dash->assertSee(route('admin.laporan.eksporExcel', ['periode' => '30hari']), false);
        $dash->assertSee(route('admin.laporan.eksporPdf', ['periode' => '30hari']), false);
        $dash->assertDontSee('Ekspor CSV');
        $dash->assertDontSee('ekspor-csv');
        $dash->assertSee('Diproses / Menunggu');
        $dash->assertSee('Tidak diambil (Hangus)');

        $excelRes = $this->withSession(['admin_id' => 1])
            ->get(route('admin.laporan.eksporExcel', ['periode' => '30hari']));
        $excelRes->assertOk();
        $spreadsheet = $this->bacaSpreadsheetDariResponse($excelRes);
        $this->assertNotNull($spreadsheet->getSheetByName('Laporan Transaksi'));
        $spreadsheet->disconnectWorksheets();

        $pdfRes = $this->withSession(['admin_id' => 1])
            ->get(route('admin.laporan.eksporPdf', [
                'periode' => 'custom',
                'dari'    => '2026-11-23',
                'sampai'  => '2026-12-22',
            ]));
        $pdfRes->assertOk();
        $this->assertStringContainsString('application/pdf', (string) $pdfRes->headers->get('content-type'));
        $this->assertStringContainsString(
            'laporan-transaksi-lastbite-20261123-sd-20261222.pdf',
            (string) $pdfRes->headers->get('content-disposition')
        );
        $this->assertStringStartsWith('%PDF-', $pdfRes->streamedContent());
    }
}
