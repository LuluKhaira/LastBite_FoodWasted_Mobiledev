<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="UTF-8">
    <title>Laporan Transaksi Lastbite</title>
    <style>
        @page {
            margin: 14mm 12mm;
        }
        body {
            font-family: Helvetica, Arial, sans-serif;
            font-size: 9.5pt;
            color: #1F2937;
            margin: 0;
            padding: 0;
        }
        .judul {
            font-size: 16pt;
            font-weight: bold;
            color: #2E5E2A;
            margin: 0 0 3px 0;
        }
        .periode {
            font-size: 10pt;
            font-weight: bold;
            color: #1F2937;
            margin: 0 0 2px 0;
        }
        .catatan {
            font-size: 8.5pt;
            font-style: italic;
            color: #4B5563;
            margin: 0 0 12px 0;
        }
        .grid-blok {
            width: 100%;
            border-collapse: collapse;
            margin-bottom: 14px;
        }
        .grid-blok > tbody > tr > td {
            vertical-align: top;
            padding: 0;
        }
        .blok-tabel {
            width: 100%;
            border-collapse: collapse;
        }
        .blok-header {
            background-color: #2E5E2A;
            color: #FFFFFF;
            font-weight: bold;
            font-size: 9.5pt;
            padding: 6px 8px;
            text-align: left;
        }
        .blok-tabel td {
            padding: 5px 8px;
            border-bottom: 1px solid #BFBFBF;
            font-size: 9pt;
        }
        .blok-nilai {
            text-align: right;
            font-weight: bold;
            white-space: nowrap;
        }
        .subjudul {
            font-size: 10.5pt;
            font-weight: bold;
            color: #2E5E2A;
            margin: 6px 0 6px 0;
        }
        table.detail {
            width: 100%;
            border-collapse: collapse;
            table-layout: fixed;
        }
        table.detail thead {
            display: table-header-group;
        }
        table.detail thead th {
            background-color: #2E5E2A;
            color: #FFFFFF;
            font-weight: bold;
            font-size: 9pt;
            padding: 7px 6px;
            text-align: center;
            border: 1px solid #2E5E2A;
        }
        table.detail tbody td,
        table.detail tfoot td {
            border: 1px solid #BFBFBF;
            padding: 5px 6px;
            font-size: 8.5pt;
            vertical-align: middle;
            word-wrap: break-word;
        }
        table.detail tbody tr.genap td.sel-data {
            background-color: #F2F2F2;
        }
        .tengah { text-align: center; }
        .kanan { text-align: right; white-space: nowrap; }
        .st-selesai {
            background-color: #C6EFCE;
            color: #006100;
            font-weight: bold;
            text-align: center;
        }
        .st-diproses {
            background-color: #FFEB9C;
            color: #9C5700;
            font-weight: bold;
            text-align: center;
        }
        .st-dibatalkan {
            background-color: #FFC7CE;
            color: #9C0006;
            font-weight: bold;
            text-align: center;
        }
        .st-netral {
            background-color: #E5E7EB;
            color: #374151;
            font-weight: bold;
            text-align: center;
        }
        table.detail tfoot td {
            background-color: #E2F0D9;
            font-weight: bold;
        }
        .kosong {
            text-align: center;
            font-style: italic;
            color: #4B5563;
            padding: 12px 6px;
        }
    </style>
</head>
<body>
    <p class="judul">Laporan Transaksi Lastbite</p>
    <p class="periode">{{ $periodeTeks }}</p>
    <p class="catatan">Total, biaya admin, dan porsi di ringkasan hanya menghitung pesanan berstatus Selesai.</p>

    <table class="grid-blok">
        <tr>
            <td style="width: 49%; padding-right: 10px;">
                <table class="blok-tabel">
                    <thead>
                        <tr>
                            <th colspan="2" class="blok-header">RINGKASAN</th>
                        </tr>
                    </thead>
                    <tbody>
                        <tr>
                            <td>Total Transaksi (Rp)</td>
                            <td class="blok-nilai">Rp {{ number_format((float) $ringkasan['totalTransaksi'], 0, ',', '.') }}</td>
                        </tr>
                        <tr>
                            <td>Pendapatan Biaya Admin (Rp)</td>
                            <td class="blok-nilai">Rp {{ number_format((float) $ringkasan['pendapatanBiayaAdmin'], 0, ',', '.') }}</td>
                        </tr>
                        <tr>
                            <td>Jumlah Pesanan Selesai</td>
                            <td class="blok-nilai">{{ number_format((int) $ringkasan['jumlahPesananSelesai'], 0, ',', '.') }}</td>
                        </tr>
                        <tr>
                            <td>Porsi Terjual</td>
                            <td class="blok-nilai">{{ number_format((int) $ringkasan['porsiTerjual'], 0, ',', '.') }}</td>
                        </tr>
                        <tr>
                            <td>Rata-rata Biaya Admin per Pesanan (Rp)</td>
                            <td class="blok-nilai">Rp {{ number_format($ringkasan['jumlahPesananSelesai'] > 0 ? (float) $ringkasan['rataBiayaAdmin'] : 0, 0, ',', '.') }}</td>
                        </tr>
                    </tbody>
                </table>
            </td>
            <td style="width: 51%; padding-left: 10px;">
                <table class="blok-tabel">
                    <thead>
                        <tr>
                            <th colspan="2" class="blok-header">STATUS PESANAN</th>
                        </tr>
                    </thead>
                    <tbody>
                        <tr>
                            <td>Selesai</td>
                            <td class="blok-nilai">{{ number_format((int) ($statusPesanan['selesai'] ?? 0), 0, ',', '.') }}</td>
                        </tr>
                        <tr>
                            <td>Diproses / Menunggu</td>
                            <td class="blok-nilai">{{ number_format((int) ($statusPesanan['diproses'] ?? 0), 0, ',', '.') }}</td>
                        </tr>
                        <tr>
                            <td>Tidak diambil (Hangus)</td>
                            <td class="blok-nilai">{{ number_format((int) ($statusPesanan['tidakDiambil'] ?? 0), 0, ',', '.') }}</td>
                        </tr>
                        <tr>
                            <td>Dibatalkan</td>
                            <td class="blok-nilai">{{ number_format((int) ($statusPesanan['dibatalkan'] ?? 0), 0, ',', '.') }}</td>
                        </tr>
                        @foreach (($statusPesanan['statusLainnya'] ?? []) as $lain)
                            <tr>
                                <td>{{ $lain['label'] }}</td>
                                <td class="blok-nilai">{{ number_format((int) $lain['jumlah'], 0, ',', '.') }}</td>
                            </tr>
                        @endforeach
                    </tbody>
                </table>
            </td>
        </tr>
    </table>

    <p class="subjudul">DETAIL TRANSAKSI</p>

    <table class="detail">
        <thead>
            <tr>
                <th style="width: 12%;">ID Pesanan</th>
                <th style="width: 12%;">Tanggal</th>
                <th style="width: 12%;">Mitra</th>
                <th style="width: 21%;">Produk</th>
                <th style="width: 11%;">Kategori</th>
                <th style="width: 6%;">Porsi</th>
                <th style="width: 9%;">Total (Rp)</th>
                <th style="width: 9%;">Biaya Admin (Rp)</th>
                <th style="width: 8%;">Status</th>
            </tr>
        </thead>
        <tbody>
            @if ((int) ($totalSemua['jumlahPesanan'] ?? 0) === 0)
                <tr>
                    <td colspan="9" class="kosong">Belum ada transaksi pada periode ini</td>
                </tr>
            @else
                @php $no = 0; @endphp
                @foreach ($transaksi as $row)
                    @php
                        $no++;
                        $statusInfo = \App\Services\LaporanStatistikService::infoStatus((string) $row->status);
                        $tgl = $row->created_at
                            ? \Carbon\Carbon::parse($row->created_at)->timezone('Asia/Jakarta')->format('d/m/Y H:i')
                            : '-';
                        $kelasStatus = match ($statusInfo['kelompok']) {
                            'selesai'    => 'st-selesai',
                            'diproses'   => 'st-diproses',
                            'dibatalkan' => 'st-dibatalkan',
                            default      => 'st-netral',
                        };
                    @endphp
                    <tr class="{{ $no % 2 === 0 ? 'genap' : '' }}">
                        <td class="sel-data">{{ $row->kode }}</td>
                        <td class="sel-data tengah">{{ $tgl }}</td>
                        <td class="sel-data">{{ $row->nama_mitra }}</td>
                        <td class="sel-data">{{ $row->produk }}</td>
                        <td class="sel-data">{{ $row->nama_kategori }}</td>
                        <td class="sel-data tengah">{{ number_format((int) $row->qty, 0, ',', '.') }}</td>
                        <td class="sel-data kanan">Rp {{ number_format((float) $row->total, 0, ',', '.') }}</td>
                        <td class="sel-data kanan">Rp {{ number_format((float) $row->biaya_layanan, 0, ',', '.') }}</td>
                        <td class="{{ $kelasStatus }}">{{ $statusInfo['label'] }}</td>
                    </tr>
                @endforeach
            @endif
        </tbody>
        @if ((int) ($totalSemua['jumlahPesanan'] ?? 0) > 0)
            <tfoot>
                <tr>
                    <td colspan="5">Total semua status</td>
                    <td class="tengah">{{ number_format((int) ($totalSemua['porsi'] ?? 0), 0, ',', '.') }}</td>
                    <td class="kanan">Rp {{ number_format((float) ($totalSemua['totalTransaksi'] ?? 0), 0, ',', '.') }}</td>
                    <td class="kanan">Rp {{ number_format((float) ($totalSemua['biayaAdmin'] ?? 0), 0, ',', '.') }}</td>
                    <td></td>
                </tr>
                <tr>
                    <td colspan="5">Total pesanan Selesai</td>
                    <td class="tengah">{{ number_format((int) ($ringkasan['porsiTerjual'] ?? 0), 0, ',', '.') }}</td>
                    <td class="kanan">Rp {{ number_format((float) ($ringkasan['totalTransaksi'] ?? 0), 0, ',', '.') }}</td>
                    <td class="kanan">Rp {{ number_format((float) ($ringkasan['pendapatanBiayaAdmin'] ?? 0), 0, ',', '.') }}</td>
                    <td></td>
                </tr>
            </tfoot>
        @endif
    </table>
</body>
</html>
