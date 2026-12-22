@php
    $komposisi = $statistik['surplus']['komposisiKategori'];
    $status = $statistik['statusPesanan'];
    $totalStatus = max(1, (int) $status['total']);
    $warnaKategori = ['#2F5D34', '#A7C957', '#FFB07C', '#4E7554', '#7FB069', '#D97706'];
@endphp

<div class="grid grid-cols-1 md:grid-cols-2 gap-5">
    {{-- 6A. Kartu Komposisi Kategori (Donut) --}}
    <section class="rounded-3xl bg-white p-6 shadow-sm border border-[#A7C957]/25">
        <div class="flex items-center justify-between gap-2 mb-4">
            <div>
                <h2 class="text-base font-extrabold text-[#1D3E21]">Komposisi Kategori Surplus</h2>
                <p class="text-xs text-[#4E7554]">Distribusi porsi terselamatkan (pesanan selesai)</p>
            </div>
            <span class="material-symbols-outlined text-[#4E7554]">donut_large</span>
        </div>

        @if ($komposisi->isEmpty())
            <div class="rounded-2xl bg-[#F8F6F2] p-8 text-center text-xs font-semibold text-[#4E7554]">
                Belum ada transaksi selesai untuk menampilkan komposisi kategori pada periode ini.
            </div>
        @else
            <div class="grid grid-cols-1 sm:grid-cols-2 gap-4 items-center">
                <div class="h-44 flex items-center justify-center">
                    <canvas id="grafikKomposisiKategori" aria-label="Grafik komposisi kategori"></canvas>
                </div>
                <ul class="space-y-2.5 text-xs">
                    @php $totalKatPorsi = max(1, (int) $komposisi->sum('porsi')); @endphp
                    @foreach ($komposisi as $idx => $item)
                        @php
                            $persen = round(($item['porsi'] / $totalKatPorsi) * 100);
                            $warna = $warnaKategori[$idx % count($warnaKategori)];
                        @endphp
                        <li class="flex items-center justify-between gap-2">
                            <span class="inline-flex items-center gap-2 min-w-0 font-semibold text-[#1D3E21]">
                                <span class="h-2.5 w-2.5 rounded-full shrink-0" style="background-color: {{ $warna }}"></span>
                                <span class="truncate">{{ $item['nama'] }}</span>
                            </span>
                            <span class="shrink-0 font-bold text-[#4E7554]">
                                {{ $item['porsi'] }} porsi ({{ $persen }}%)
                            </span>
                        </li>
                    @endforeach
                </ul>
            </div>
        @endif
    </section>

    {{-- 6B. Kartu Status Pesanan --}}
    <section class="rounded-3xl bg-white p-6 shadow-sm border border-[#A7C957]/25 flex flex-col justify-between">
        <div class="flex items-center justify-between gap-2 mb-4">
            <div>
                <h2 class="text-base font-extrabold text-[#1D3E21]">Status Pesanan</h2>
                <p class="text-xs text-[#4E7554]">Seluruh pesanan masuk dalam periode aktif</p>
            </div>
            <span class="rounded-full bg-[#F3F6EC] px-3 py-1 text-xs font-extrabold text-[#2F5D34]">
                {{ number_format($status['total'], 0, ',', '.') }} Total
            </span>
        </div>

        @if ($status['total'] === 0)
            <div class="rounded-2xl bg-[#F8F6F2] p-8 text-center text-xs font-semibold text-[#4E7554]">
                Belum ada pesanan masuk pada periode ini.
            </div>
        @else
            <div class="space-y-4">
                @php
                    $barisStatus = [
                        ['label' => 'Selesai', 'jumlah' => $status['selesai'], 'ket' => 'Dihitung ke transaksi & surplus', 'bar' => 'bg-emerald-600', 'pill' => 'bg-emerald-100 text-emerald-800'],
                        ['label' => 'Diproses / Menunggu', 'jumlah' => $status['diproses'], 'ket' => 'Menunggu, diproses, atau siap diambil', 'bar' => 'bg-amber-500', 'pill' => 'bg-amber-100 text-amber-800'],
                        ['label' => 'Tidak diambil (Hangus)', 'jumlah' => $status['tidakDiambil'] ?? 0, 'ket' => 'Melewati batas waktu pengambilan', 'bar' => 'bg-slate-500', 'pill' => 'bg-slate-100 text-slate-700'],
                        ['label' => 'Dibatalkan', 'jumlah' => $status['dibatalkan'], 'ket' => 'Dibatalkan atau ditolak', 'bar' => 'bg-rose-500', 'pill' => 'bg-rose-100 text-rose-700'],
                    ];
                    foreach (($status['statusLainnya'] ?? []) as $lain) {
                        $barisStatus[] = [
                            'label'  => $lain['label'],
                            'jumlah' => $lain['jumlah'],
                            'ket'    => 'Status lainnya',
                            'bar'    => 'bg-slate-400',
                            'pill'   => 'bg-slate-100 text-slate-700',
                        ];
                    }
                @endphp
                @foreach ($barisStatus as $bs)
                    @php $pct = round(($bs['jumlah'] / $totalStatus) * 100); @endphp
                    <div class="space-y-1.5">
                        <div class="flex items-center justify-between text-xs">
                            <div class="flex items-center gap-2">
                                <span class="rounded-full px-2.5 py-0.5 font-bold {{ $bs['pill'] }}">{{ $bs['label'] }}</span>
                                <span class="text-[#4E7554]">{{ $bs['ket'] }}</span>
                            </div>
                            <span class="font-extrabold text-[#1D3E21]">
                                {{ number_format($bs['jumlah'], 0, ',', '.') }} ({{ $pct }}%)
                            </span>
                        </div>
                        <div class="h-2.5 w-full overflow-hidden rounded-full bg-[#F1F3EF]">
                            <div class="h-full rounded-full {{ $bs['bar'] }}" style="width: {{ $pct }}%"></div>
                        </div>
                    </div>
                @endforeach
            </div>
        @endif
    </section>
</div>
