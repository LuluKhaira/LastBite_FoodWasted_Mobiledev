<?php

namespace App\Services;

use App\Models\Mitra;
use App\Models\Pesanan;
use Carbon\Carbon;
use Illuminate\Database\Query\Builder;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

class LaporanStatistikService
{
    public const STATUS_SELESAI = ['selesai', Pesanan::STATUS_COMPLETED];

    public const STATUS_DIPROSES = [
        'menunggu',
        'diproses',
        'siap',
        Pesanan::STATUS_PENDING_PAYMENT,
        Pesanan::STATUS_WAITING_PREPARATION,
        Pesanan::STATUS_IN_PREPARATION,
        Pesanan::STATUS_READY_FOR_PICKUP,
    ];

    public const STATUS_TIDAK_DIAMBIL = [
        'tidak_diambil',
        'EXPIRED_NOT_PICKED_UP',
    ];

    public const STATUS_DIBATALKAN = [
        'dibatalkan',
        'ditolak',
        Pesanan::STATUS_CANCELLED,
    ];

    public const OPSI_PERIODE = [
        'hari_ini'  => 'Hari ini',
        '7hari'     => '7 hari',
        '30hari'    => '30 hari',
        'bulan_ini' => 'Bulan ini',
        '90hari'    => '90 hari',
        'custom'    => 'Custom',
    ];

    /**
     * Memparsing dan memvalidasi filter periode dari query string.
     */
    public function siapkanPeriode(Request $request): array
    {
        $sekarang = Carbon::now('Asia/Jakarta');
        $periode = (string) $request->query('periode', '30hari');

        if (! array_key_exists($periode, self::OPSI_PERIODE)) {
            $periode = '30hari';
        }

        $pesanError = null;
        $dariInput = trim((string) $request->query('dari', ''));
        $sampaiInput = trim((string) $request->query('sampai', ''));

        switch ($periode) {
            case 'hari_ini':
                $mulai = $sekarang->copy()->startOfDay();
                $akhir = $sekarang->copy()->endOfDay();
                $label = 'Hari ini (' . $sekarang->locale('id')->translatedFormat('d M Y') . ')';
                break;

            case '7hari':
                $mulai = $sekarang->copy()->subDays(6)->startOfDay();
                $akhir = $sekarang->copy()->endOfDay();
                $label = '7 hari terakhir';
                break;

            case 'bulan_ini':
                $mulai = $sekarang->copy()->startOfMonth()->startOfDay();
                $akhir = $sekarang->copy()->endOfDay();
                $label = 'Bulan ' . $sekarang->copy()->locale('id')->translatedFormat('F Y');
                break;

            case '90hari':
                $mulai = $sekarang->copy()->subDays(89)->startOfDay();
                $akhir = $sekarang->copy()->endOfDay();
                $label = '90 hari terakhir';
                break;

            case 'custom':
                $dariParsed = $this->parseTanggal($dariInput);
                $sampaiParsed = $this->parseTanggal($sampaiInput);

                if ($dariInput === '' || $sampaiInput === '') {
                    $pesanError = 'Silakan pilih tanggal awal dan tanggal akhir untuk filter Custom.';
                } elseif (! $dariParsed || ! $sampaiParsed) {
                    $pesanError = 'Format tanggal filter Custom tidak valid.';
                } elseif ($sampaiParsed->lt($dariParsed)) {
                    $pesanError = 'Tanggal akhir tidak boleh lebih awal dari tanggal awal.';
                }

                if ($pesanError === null && $dariParsed && $sampaiParsed) {
                    $mulai = $dariParsed->copy()->startOfDay();
                    $akhir = $sampaiParsed->copy()->endOfDay();
                    $label = $mulai->copy()->locale('id')->translatedFormat('d M Y')
                        . ' – '
                        . $akhir->copy()->locale('id')->translatedFormat('d M Y');
                } else {
                    // Saat input custom invalid, fallback rentang tetap aman tetapi tandai error.
                    $mulai = $sekarang->copy()->subDays(29)->startOfDay();
                    $akhir = $sekarang->copy()->endOfDay();
                    $label = 'Custom (periksa rentang tanggal)';
                }
                break;

            case '30hari':
            default:
                $periode = '30hari';
                $mulai = $sekarang->copy()->subDays(29)->startOfDay();
                $akhir = $sekarang->copy()->endOfDay();
                $label = '30 hari terakhir';
                break;
        }

        $jumlahHari = (int) $mulai->copy()->startOfDay()->diffInDays($akhir->copy()->startOfDay()) + 1;

        return [
            'periode'      => $periode,
            'dari'         => $dariInput !== '' ? $dariInput : $mulai->format('Y-m-d'),
            'sampai'       => $sampaiInput !== '' ? $sampaiInput : $akhir->format('Y-m-d'),
            'mulai'        => $mulai,
            'akhir'        => $akhir,
            'label'        => $label,
            'jumlahHari'   => $jumlahHari,
            'pakaiMingguan' => $jumlahHari > 31,
            'pesanError'   => $pesanError,
            'valid'        => $pesanError === null,
        ];
    }

    /**
     * Mengambil seluruh paket data statistik untuk Dashboard Laporan & Surplus.
     */
    public function ambilStatistik(Carbon $mulai, Carbon $akhir, bool $pakaiMingguan = false, bool $valid = true): array
    {
        if (! $valid || ! Schema::hasTable('pesanans')) {
            return $this->statistikKosong($pakaiMingguan);
        }

        $ringkasan = $this->ambilRingkasan($mulai, $akhir);
        $tren = $this->ambilTren($mulai, $akhir, $pakaiMingguan);
        $surplus = $this->ambilRincianSurplus($mulai, $akhir);
        $statusPesanan = $this->ambilStatusPesanan($mulai, $akhir);
        $topMitra = $this->ambilTopMitra($mulai, $akhir, 5);

        return [
            'ringkasan'     => $ringkasan,
            'tren'          => $tren,
            'surplus'       => $surplus,
            'statusPesanan' => $statusPesanan,
            'topMitra'      => $topMitra,
        ];
    }

    /**
     * Ringkasan KPI utama dari agregasi SQL (hanya pesanan status selesai).
     */
    public function ambilRingkasan(Carbon $mulai, Carbon $akhir): array
    {
        $agregatSelesai = DB::table('pesanans')
            ->whereBetween('created_at', [$mulai, $akhir])
            ->whereIn('status', self::STATUS_SELESAI)
            ->selectRaw('
                COALESCE(SUM(total), 0) as total_transaksi,
                COALESCE(SUM(biaya_layanan), 0) as pendapatan_biaya_admin,
                COALESCE(SUM(qty), 0) as porsi_terjual,
                COUNT(*) as jumlah_pesanan_selesai
            ')
            ->first();

        $totalSemua = (int) DB::table('pesanans')
            ->whereBetween('created_at', [$mulai, $akhir])
            ->count();

        $totalTransaksi = (float) ($agregatSelesai->total_transaksi ?? 0);
        $pendapatanAdmin = (float) ($agregatSelesai->pendapatan_biaya_admin ?? 0);
        $porsiTerjual = (int) ($agregatSelesai->porsi_terjual ?? 0);
        $pesananSelesai = (int) ($agregatSelesai->jumlah_pesanan_selesai ?? 0);

        $mitraAktif = Schema::hasTable('mitras')
            ? Mitra::where('status_verifikasi', 'disetujui')->count()
            : 0;

        return [
            'totalTransaksi'       => $totalTransaksi,
            'pendapatanBiayaAdmin' => $pendapatanAdmin,
            'rataBiayaAdmin'       => $pesananSelesai > 0 ? round($pendapatanAdmin / $pesananSelesai) : 0,
            'porsiTerjual'         => $porsiTerjual,
            'jumlahPesananSelesai' => $pesananSelesai,
            'totalSemuaPesanan'    => $totalSemua,
            'mitraAktif'           => $mitraAktif,
        ];
    }

    /**
     * Tren transaksi & pendapatan biaya admin per hari atau per minggu.
     */
    public function ambilTren(Carbon $mulai, Carbon $akhir, bool $pakaiMingguan = false): array
    {
        $ekspresiBucket = $pakaiMingguan
            ? 'DATE_SUB(DATE(created_at), INTERVAL WEEKDAY(created_at) DAY)'
            : 'DATE(created_at)';

        $rows = DB::table('pesanans')
            ->whereBetween('created_at', [$mulai, $akhir])
            ->whereIn('status', self::STATUS_SELESAI)
            ->selectRaw("
                {$ekspresiBucket} as bucket,
                COALESCE(SUM(total), 0) as total_transaksi,
                COALESCE(SUM(biaya_layanan), 0) as biaya_admin,
                COALESCE(SUM(qty), 0) as porsi
            ")
            ->groupByRaw($ekspresiBucket)
            ->orderByRaw("{$ekspresiBucket} ASC")
            ->get()
            ->keyBy('bucket');

        if ($rows->isEmpty()) {
            return [
                'pakaiMingguan' => $pakaiMingguan,
                'adaData'       => false,
                'labels'        => [],
                'transaksi'     => [],
                'biayaAdmin'    => [],
                'porsi'         => [],
            ];
        }

        $labels = [];
        $transaksi = [];
        $biayaAdmin = [];
        $porsi = [];

        if ($pakaiMingguan) {
            $cursor = $mulai->copy()->startOfWeek(Carbon::MONDAY);
            $batas = $akhir->copy()->startOfWeek(Carbon::MONDAY);
            while ($cursor->lte($batas)) {
                $key = $cursor->format('Y-m-d');
                $row = $rows->get($key);
                $labels[] = 'Mg ' . $cursor->locale('id')->translatedFormat('d M');
                $transaksi[] = (float) ($row->total_transaksi ?? 0);
                $biayaAdmin[] = (float) ($row->biaya_admin ?? 0);
                $porsi[] = (int) ($row->porsi ?? 0);
                $cursor->addWeek();
            }
        } else {
            $cursor = $mulai->copy()->startOfDay();
            $batas = $akhir->copy()->startOfDay();
            while ($cursor->lte($batas)) {
                $key = $cursor->format('Y-m-d');
                $row = $rows->get($key);
                $labels[] = $cursor->locale('id')->translatedFormat('d M');
                $transaksi[] = (float) ($row->total_transaksi ?? 0);
                $biayaAdmin[] = (float) ($row->biaya_admin ?? 0);
                $porsi[] = (int) ($row->porsi ?? 0);
                $cursor->addDay();
            }
        }

        return [
            'pakaiMingguan' => $pakaiMingguan,
            'adaData'       => true,
            'labels'        => $labels,
            'transaksi'     => $transaksi,
            'biayaAdmin'    => $biayaAdmin,
            'porsi'         => $porsi,
        ];
    }

    /**
     * Total surplus terselamatkan & rincian per kelompok tipe maupun kategori produk.
     */
    public function ambilRincianSurplus(Carbon $mulai, Carbon $akhir): array
    {
        $perTipe = DB::table('pesanans')
            ->leftJoin('produks', 'pesanans.produk_id', '=', 'produks.id')
            ->leftJoin('kategoris', 'produks.kategori_id', '=', 'kategoris.id')
            ->whereBetween('pesanans.created_at', [$mulai, $akhir])
            ->whereIn('pesanans.status', self::STATUS_SELESAI)
            ->selectRaw("
                COALESCE(NULLIF(produks.tipe, ''), NULLIF(kategoris.tipe, ''), 'dimakan') as kelompok_tipe,
                COALESCE(SUM(pesanans.qty), 0) as total_porsi,
                COALESCE(SUM(pesanans.makanan), 0) as total_kg,
                COALESCE(SUM(pesanans.total), 0) as total_nilai
            ")
            ->groupByRaw("COALESCE(NULLIF(produks.tipe, ''), NULLIF(kategoris.tipe, ''), 'dimakan')")
            ->get();

        $porsiMakanan = 0;
        $porsiOlahanDapur = 0;
        $porsiPakan = 0;
        $porsiPupuk = 0;
        $totalBeratKg = 0.0;

        foreach ($perTipe as $row) {
            $tipe = strtolower((string) $row->kelompok_tipe);
            $qty = (int) $row->total_porsi;
            $totalBeratKg += (float) $row->total_kg;

            if ($tipe === 'dimakan') {
                $porsiMakanan += $qty;
            } elseif ($tipe === 'pakan') {
                $porsiPakan += $qty;
            } elseif (in_array($tipe, ['kompos', 'pupuk'], true)) {
                $porsiPupuk += $qty;
            } else {
                $porsiOlahanDapur += $qty;
            }
        }

        $komposisi = DB::table('pesanans')
            ->leftJoin('produks', 'pesanans.produk_id', '=', 'produks.id')
            ->leftJoin('kategoris', 'produks.kategori_id', '=', 'kategoris.id')
            ->whereBetween('pesanans.created_at', [$mulai, $akhir])
            ->whereIn('pesanans.status', self::STATUS_SELESAI)
            ->selectRaw("
                COALESCE(NULLIF(produks.kategori, ''), NULLIF(kategoris.nama, ''), 'Lainnya') as nama_kategori,
                COALESCE(NULLIF(produks.tipe, ''), NULLIF(kategoris.tipe, ''), 'dimakan') as kelompok_tipe,
                COALESCE(SUM(pesanans.qty), 0) as total_porsi,
                COALESCE(SUM(pesanans.total), 0) as total_nilai,
                COUNT(*) as jumlah_pesanan
            ")
            ->groupByRaw("
                COALESCE(NULLIF(produks.kategori, ''), NULLIF(kategoris.nama, ''), 'Lainnya'),
                COALESCE(NULLIF(produks.tipe, ''), NULLIF(kategoris.tipe, ''), 'dimakan')
            ")
            ->orderByDesc('total_porsi')
            ->get()
            ->map(fn ($r) => [
                'nama'          => $r->nama_kategori,
                'tipe'          => $r->kelompok_tipe,
                'porsi'         => (int) $r->total_porsi,
                'nilai'         => (float) $r->total_nilai,
                'jumlahPesanan' => (int) $r->jumlah_pesanan,
            ])
            ->values();

        $totalPorsi = $porsiMakanan + $porsiOlahanDapur + $porsiPakan + $porsiPupuk;

        return [
            'totalPorsi'        => $totalPorsi,
            'totalBeratKg'      => round($totalBeratKg, 2),
            'rincianKelompok'   => [
                'makanan'      => $porsiMakanan,
                'olahanDapur'  => $porsiOlahanDapur,
                'pakanTernak'  => $porsiPakan,
                'pupukKompos'  => $porsiPupuk,
            ],
            'komposisiKategori' => $komposisi,
        ];
    }

    /**
     * Agregasi jumlah pesanan berdasarkan bucket status agar konsisten antara
     * dashboard Status Pesanan dan blok STATUS PESANAN pada Ekspor Excel.
     * Jumlah seluruh bucket selalu sama dengan total baris laporan.
     */
    public function ambilStatusPesanan(Carbon $mulai, Carbon $akhir): array
    {
        $selesaiSql = $this->daftarSql(self::STATUS_SELESAI);
        $diprosesSql = $this->daftarSql(self::STATUS_DIPROSES);
        $tidakDiambilSql = $this->daftarSql(self::STATUS_TIDAK_DIAMBIL);
        $dibatalkanSql = $this->daftarSql(self::STATUS_DIBATALKAN);
        $semuaTerpetakanSql = $this->daftarSql(array_merge(
            self::STATUS_SELESAI,
            self::STATUS_DIPROSES,
            self::STATUS_TIDAK_DIAMBIL,
            self::STATUS_DIBATALKAN
        ));

        $row = DB::table('pesanans')
            ->whereBetween('created_at', [$mulai, $akhir])
            ->selectRaw("
                SUM(CASE WHEN status IN ({$selesaiSql}) THEN 1 ELSE 0 END) as selesai,
                SUM(CASE WHEN status IN ({$diprosesSql}) THEN 1 ELSE 0 END) as diproses,
                SUM(CASE WHEN status IN ({$tidakDiambilSql}) THEN 1 ELSE 0 END) as tidak_diambil,
                SUM(CASE WHEN status IN ({$dibatalkanSql}) THEN 1 ELSE 0 END) as dibatalkan,
                SUM(CASE WHEN status NOT IN ({$semuaTerpetakanSql}) OR status IS NULL THEN 1 ELSE 0 END) as lainnya,
                COUNT(*) as total
            ")
            ->first();

        $lainnyaCount = (int) ($row->lainnya ?? 0);
        $statusLainnya = [];
        if ($lainnyaCount > 0) {
            $terpetakan = array_merge(
                self::STATUS_SELESAI,
                self::STATUS_DIPROSES,
                self::STATUS_TIDAK_DIAMBIL,
                self::STATUS_DIBATALKAN
            );
            $statusLainnya = DB::table('pesanans')
                ->whereBetween('created_at', [$mulai, $akhir])
                ->where(function ($q) use ($terpetakan) {
                    $q->whereNotIn('status', $terpetakan)->orWhereNull('status');
                })
                ->selectRaw("COALESCE(NULLIF(status, ''), 'lainnya') as status_raw, COUNT(*) as jumlah")
                ->groupByRaw("COALESCE(NULLIF(status, ''), 'lainnya')")
                ->get()
                ->map(fn ($r) => [
                    'status' => (string) $r->status_raw,
                    'label'  => self::infoStatus((string) $r->status_raw)['label'],
                    'jumlah' => (int) $r->jumlah,
                ])
                ->all();
        }

        return [
            'selesai'       => (int) ($row->selesai ?? 0),
            'diproses'      => (int) ($row->diproses ?? 0),
            'tidakDiambil'  => (int) ($row->tidak_diambil ?? 0),
            'dibatalkan'    => (int) ($row->dibatalkan ?? 0),
            'lainnya'       => $lainnyaCount,
            'statusLainnya' => $statusLainnya,
            'total'         => (int) ($row->total ?? 0),
        ];
    }

    /**
     * Agregasi total semua status (porsi, nilai transaksi, biaya admin) via SQL
     * untuk baris total tabel detail laporan.
     */
    public function ambilTotalSemuaStatus(Carbon $mulai, Carbon $akhir): array
    {
        if (! Schema::hasTable('pesanans')) {
            return ['porsi' => 0, 'totalTransaksi' => 0, 'biayaAdmin' => 0, 'jumlahPesanan' => 0];
        }

        $row = DB::table('pesanans')
            ->whereBetween('created_at', [$mulai, $akhir])
            ->selectRaw('
                COALESCE(SUM(qty), 0) as total_porsi,
                COALESCE(SUM(total), 0) as total_transaksi,
                COALESCE(SUM(biaya_layanan), 0) as total_biaya_admin,
                COUNT(*) as jumlah_pesanan
            ')
            ->first();

        return [
            'porsi'          => (int) ($row->total_porsi ?? 0),
            'totalTransaksi' => (float) ($row->total_transaksi ?? 0),
            'biayaAdmin'     => (float) ($row->total_biaya_admin ?? 0),
            'jumlahPesanan'  => (int) ($row->jumlah_pesanan ?? 0),
        ];
    }

    /**
     * Top N mitra berdasarkan nilai transaksi selesai pada periode aktif.
     */
    public function ambilTopMitra(Carbon $mulai, Carbon $akhir, int $limit = 5)
    {
        return DB::table('pesanans')
            ->leftJoin('mitras', 'pesanans.id_mitra', '=', 'mitras.id_mitra')
            ->whereBetween('pesanans.created_at', [$mulai, $akhir])
            ->whereIn('pesanans.status', self::STATUS_SELESAI)
            ->selectRaw("
                pesanans.id_mitra,
                COALESCE(NULLIF(mitras.nama_usaha, ''), NULLIF(pesanans.penjual, ''), 'Mitra Lastbite') as nama_usaha,
                COALESCE(NULLIF(mitras.alamat, ''), '-') as alamat,
                mitras.foto_profil,
                COUNT(*) as jumlah_pesanan,
                COALESCE(SUM(pesanans.qty), 0) as total_porsi,
                COALESCE(SUM(pesanans.total), 0) as total_transaksi,
                COALESCE(SUM(pesanans.biaya_layanan), 0) as total_biaya_admin
            ")
            ->groupBy('pesanans.id_mitra', 'mitras.nama_usaha', 'pesanans.penjual', 'mitras.alamat', 'mitras.foto_profil')
            ->orderByDesc('total_transaksi')
            ->limit($limit)
            ->get()
            ->map(function ($m) {
                $m->foto_url = Mitra::resolveFotoProfilUrl($m->foto_profil ?? null);
                return $m;
            })
            ->values();
    }

    /**
     * Query builder untuk Tabel Laporan Transaksi, Ekspor Excel, dan Ekspor PDF.
     * Menampilkan seluruh status (selesai, diproses, dibatalkan) pada periode aktif.
     */
    public function queryLaporanTransaksi(Carbon $mulai, Carbon $akhir): Builder
    {
        return DB::table('pesanans')
            ->leftJoin('mitras', 'pesanans.id_mitra', '=', 'mitras.id_mitra')
            ->leftJoin('produks', 'pesanans.produk_id', '=', 'produks.id')
            ->leftJoin('kategoris', 'produks.kategori_id', '=', 'kategoris.id')
            ->whereBetween('pesanans.created_at', [$mulai, $akhir])
            ->select([
                'pesanans.id',
                'pesanans.kode',
                'pesanans.created_at',
                'pesanans.qty',
                'pesanans.total',
                'pesanans.biaya_layanan',
                'pesanans.status',
                'pesanans.status_bayar',
                'pesanans.produk',
                DB::raw("COALESCE(NULLIF(mitras.nama_usaha, ''), NULLIF(pesanans.penjual, ''), 'Mitra Lastbite') as nama_mitra"),
                DB::raw("COALESCE(NULLIF(produks.kategori, ''), NULLIF(kategoris.nama, ''), 'Umum') as nama_kategori"),
            ])
            ->orderByDesc('pesanans.created_at')
            ->orderByDesc('pesanans.id');
    }

    /**
     * Memetakan status raw DB ke label & kategori warna UI.
     */
    public static function infoStatus(string $status): array
    {
        if (in_array($status, self::STATUS_SELESAI, true)) {
            return [
                'kelompok' => 'selesai',
                'label'    => 'Selesai',
                'kelas'    => 'bg-emerald-100 text-emerald-800',
            ];
        }

        if (in_array($status, self::STATUS_TIDAK_DIAMBIL, true)) {
            return [
                'kelompok' => 'tidak_diambil',
                'label'    => 'Tidak diambil (Hangus)',
                'kelas'    => 'bg-slate-100 text-slate-700',
            ];
        }

        if (in_array($status, self::STATUS_DIBATALKAN, true)) {
            return [
                'kelompok' => 'dibatalkan',
                'label'    => 'Dibatalkan',
                'kelas'    => 'bg-red-100 text-red-700',
            ];
        }

        if ($status === 'siap' || $status === Pesanan::STATUS_READY_FOR_PICKUP) {
            return [
                'kelompok' => 'diproses',
                'label'    => 'Siap Diambil',
                'kelas'    => 'bg-sky-100 text-sky-800',
            ];
        }

        if (in_array($status, self::STATUS_DIPROSES, true)) {
            return [
                'kelompok' => 'diproses',
                'label'    => 'Diproses',
                'kelas'    => 'bg-amber-100 text-amber-800',
            ];
        }

        $labelLain = trim($status) !== ''
            ? ucfirst(str_replace('_', ' ', trim($status)))
            : 'Lainnya';

        return [
            'kelompok' => 'lainnya',
            'label'    => $labelLain,
            'kelas'    => 'bg-slate-100 text-slate-700',
        ];
    }

    private function statistikKosong(bool $pakaiMingguan): array
    {
        return [
            'ringkasan' => [
                'totalTransaksi'       => 0,
                'pendapatanBiayaAdmin' => 0,
                'rataBiayaAdmin'       => 0,
                'porsiTerjual'         => 0,
                'jumlahPesananSelesai' => 0,
                'totalSemuaPesanan'    => 0,
                'mitraAktif'           => Schema::hasTable('mitras') ? Mitra::where('status_verifikasi', 'disetujui')->count() : 0,
            ],
            'tren' => [
                'pakaiMingguan' => $pakaiMingguan,
                'adaData'       => false,
                'labels'        => [],
                'transaksi'     => [],
                'biayaAdmin'    => [],
                'porsi'         => [],
            ],
            'surplus' => [
                'totalPorsi'        => 0,
                'totalBeratKg'      => 0.0,
                'rincianKelompok'   => [
                    'makanan'     => 0,
                    'olahanDapur' => 0,
                    'pakanTernak' => 0,
                    'pupukKompos' => 0,
                ],
                'komposisiKategori' => collect(),
            ],
            'statusPesanan' => [
                'selesai'       => 0,
                'diproses'      => 0,
                'tidakDiambil'  => 0,
                'dibatalkan'    => 0,
                'lainnya'       => 0,
                'statusLainnya' => [],
                'total'         => 0,
            ],
            'topMitra' => collect(),
        ];
    }

    private function parseTanggal(string $nilai): ?Carbon
    {
        if (! preg_match('/^\d{4}-\d{2}-\d{2}$/', $nilai)) {
            return null;
        }
        try {
            $tgl = Carbon::createFromFormat('Y-m-d', $nilai, 'Asia/Jakarta');
            return $tgl && $tgl->format('Y-m-d') === $nilai ? $tgl : null;
        } catch (\Throwable $e) {
            return null;
        }
    }

    private function daftarSql(array $nilai): string
    {
        return implode(',', array_map(fn ($v) => "'" . addslashes((string) $v) . "'", $nilai));
    }
}
