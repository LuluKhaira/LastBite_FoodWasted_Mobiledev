@php
    $ringkasan = $statistik['ringkasan'];
@endphp

<section class="overflow-hidden rounded-3xl bg-white shadow-sm border border-[#A7C957]/25">
    <div class="flex flex-wrap items-center justify-between gap-3 px-6 py-5 border-b border-[#A7C957]/20">
        <div>
            <h2 class="text-lg font-extrabold text-[#1D3E21]">Laporan Transaksi</h2>
            <p class="text-xs text-[#4E7554]">
                Seluruh transaksi pesanan pada periode <span class="font-bold">{{ strtolower($filter['label']) }}</span>.
            </p>
        </div>
        <span class="rounded-full bg-[#F3F6EC] px-3 py-1 text-xs font-bold text-[#2F5D34]">
            Menampilkan {{ $transaksi->total() }} pesanan
        </span>
    </div>

    <div class="overflow-x-auto">
        <table class="w-full min-w-[820px] text-left text-xs sm:text-sm">
            <thead class="bg-[#A7C957]/20 text-[11px] font-bold uppercase tracking-wide text-[#4E7554]">
                <tr>
                    <th class="px-5 py-3.5">ID Pesanan</th>
                    <th class="px-3 py-3.5">Tanggal</th>
                    <th class="px-3 py-3.5">Mitra</th>
                    <th class="px-3 py-3.5">Produk</th>
                    <th class="px-3 py-3.5 text-center">Porsi</th>
                    <th class="px-3 py-3.5 text-right">Total</th>
                    <th class="px-3 py-3.5 text-right">Biaya Admin</th>
                    <th class="px-5 py-3.5 text-center">Status</th>
                </tr>
            </thead>
            <tbody class="divide-y divide-[#F1F3EF]">
                @forelse ($transaksi as $item)
                    @php
                        $st = \App\Services\LaporanStatistikService::infoStatus((string) $item->status);
                        $tgl = $item->created_at
                            ? \Carbon\Carbon::parse($item->created_at)->timezone('Asia/Jakarta')->locale('id')->translatedFormat('d M Y, H:i')
                            : '-';
                    @endphp
                    <tr class="hover:bg-[#FAFBF7] transition-colors">
                        <td class="px-5 py-3.5 font-bold text-[#1D3E21] whitespace-nowrap">{{ $item->kode }}</td>
                        <td class="px-3 py-3.5 text-xs text-[#4E7554] whitespace-nowrap">{{ $tgl }} WIB</td>
                        <td class="px-3 py-3.5 font-semibold text-[#2F5D34]">{{ $item->nama_mitra }}</td>
                        <td class="px-3 py-3.5">
                            <p class="font-semibold text-[#1D3E21]">{{ $item->produk }}</p>
                            <p class="text-[11px] text-[#4E7554]">{{ $item->nama_kategori }}</p>
                        </td>
                        <td class="px-3 py-3.5 text-center font-bold text-[#1D3E21]">{{ (int) $item->qty }}</td>
                        <td class="px-3 py-3.5 text-right font-bold text-[#1D3E21] whitespace-nowrap">
                            Rp {{ number_format($item->total, 0, ',', '.') }}
                        </td>
                        <td class="px-3 py-3.5 text-right font-semibold text-[#4E7554] whitespace-nowrap">
                            Rp {{ number_format($item->biaya_layanan, 0, ',', '.') }}
                        </td>
                        <td class="px-5 py-3.5 text-center whitespace-nowrap">
                            <span class="inline-flex items-center rounded-full px-2.5 py-1 text-[11px] font-bold {{ $st['kelas'] }}">
                                {{ $st['label'] }}
                            </span>
                        </td>
                    </tr>
                @empty
                    <tr>
                        <td colspan="8" class="px-6 py-12 text-center text-sm font-semibold text-[#4E7554]">
                            Belum ada transaksi pada periode ini.
                        </td>
                    </tr>
                @endforelse
            </tbody>

            @if ($transaksi->total() > 0)
                <tfoot class="border-t-2 border-[#A7C957]/40 bg-[#F4F8EC] text-xs sm:text-sm font-extrabold text-[#1D3E21]">
                    <tr>
                        <td colspan="4" class="px-5 py-4">
                            Total Pesanan Selesai (Periode {{ $filter['label'] }})
                            <span class="ml-1 font-semibold text-xs text-[#4E7554]">
                                • {{ number_format($ringkasan['jumlahPesananSelesai'], 0, ',', '.') }} pesanan selesai
                            </span>
                        </td>
                        <td class="px-3 py-4 text-center">{{ number_format($ringkasan['porsiTerjual'], 0, ',', '.') }}</td>
                        <td class="px-3 py-4 text-right whitespace-nowrap">
                            Rp {{ number_format($ringkasan['totalTransaksi'], 0, ',', '.') }}
                        </td>
                        <td class="px-3 py-4 text-right whitespace-nowrap">
                            Rp {{ number_format($ringkasan['pendapatanBiayaAdmin'], 0, ',', '.') }}
                        </td>
                        <td class="px-5 py-4 text-center text-xs font-bold text-[#2F5D34]">Selesai</td>
                    </tr>
                </tfoot>
            @endif
        </table>
    </div>

    @if ($transaksi->hasPages())
        <div class="px-6 py-4 border-t border-[#A7C957]/20">
            {{ $transaksi->links() }}
        </div>
    @endif
</section>
