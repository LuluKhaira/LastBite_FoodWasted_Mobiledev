@php
    $ringkasan = $statistik['ringkasan'];
    $tren = $statistik['tren'];
    $surplus = $statistik['surplus'];
    $rincian = $surplus['rincianKelompok'];
@endphp

<div class="grid grid-cols-1 md:grid-cols-3 gap-5">
    {{-- 3. Kartu Total Transaksi + Grafik Batang Tren --}}
    <article class="rounded-3xl bg-white p-5 shadow-sm border border-[#A7C957]/35 flex flex-col justify-between gap-4">
        <div>
            <div class="flex items-center justify-between gap-2">
                <span class="text-xs font-bold uppercase tracking-wide text-[#4E7554]">Total Transaksi</span>
                <span class="rounded-full bg-[#A7C957]/30 px-2.5 py-0.5 text-[11px] font-bold text-[#2F5D34]">
                    {{ $tren['pakaiMingguan'] ? 'Per Minggu' : 'Per Hari' }}
                </span>
            </div>
            <p class="mt-2 text-2xl font-extrabold text-[#1D3E21]">
                Rp {{ number_format($ringkasan['totalTransaksi'], 0, ',', '.') }}
            </p>
            <div class="mt-2 flex flex-wrap items-center gap-x-3 gap-y-1 text-xs font-semibold text-[#4E7554]">
                <span>{{ number_format($ringkasan['jumlahPesananSelesai'], 0, ',', '.') }} pesanan selesai</span>
                <span>•</span>
                <span>{{ number_format($ringkasan['porsiTerjual'], 0, ',', '.') }} porsi terjual</span>
            </div>
        </div>

        <div class="h-36 w-full rounded-2xl bg-[#F9FBF5] p-2.5 border border-[#A7C957]/20">
            @if ($tren['adaData'])
                <canvas id="grafikTrenTransaksi" aria-label="Grafik tren transaksi"></canvas>
            @else
                <div class="h-full grid place-items-center text-center text-xs font-semibold text-[#4E7554] px-3">
                    Belum ada transaksi selesai pada periode ini.
                </div>
            @endif
        </div>
    </article>

    {{-- 4. Kartu Pendapatan Biaya Admin + Grafik Garis Tren --}}
    <article class="rounded-3xl bg-white p-5 shadow-sm border border-[#FFB07C]/45 flex flex-col justify-between gap-4">
        <div>
            <div class="flex items-center justify-between gap-2">
                <span class="text-xs font-bold uppercase tracking-wide text-[#7C4A22]">Pendapatan Biaya Admin</span>
                <span class="rounded-full bg-[#FFB07C]/30 px-2.5 py-0.5 text-[11px] font-bold text-[#7C4A22]">
                    {{ $tren['pakaiMingguan'] ? 'Per Minggu' : 'Per Hari' }}
                </span>
            </div>
            <p class="mt-2 text-2xl font-extrabold text-[#1D3E21]">
                Rp {{ number_format($ringkasan['pendapatanBiayaAdmin'], 0, ',', '.') }}
            </p>
            <p class="mt-2 text-xs font-semibold text-[#4E7554]">
                Rata-rata <span class="font-bold text-[#2F5D34]">Rp {{ number_format($ringkasan['rataBiayaAdmin'], 0, ',', '.') }}</span> / pesanan selesai
            </p>
        </div>

        <div class="h-36 w-full rounded-2xl bg-[#FFFBF7] p-2.5 border border-[#FFB07C]/25">
            @if ($tren['adaData'])
                <canvas id="grafikTrenBiayaAdmin" aria-label="Grafik tren biaya admin"></canvas>
            @else
                <div class="h-full grid place-items-center text-center text-xs font-semibold text-[#4E7554] px-3">
                    Belum ada pendapatan biaya admin pada periode ini.
                </div>
            @endif
        </div>
    </article>

    {{-- 5. Kartu Surplus Terselamatkan + Rincian Kategori --}}
    <article class="rounded-3xl bg-gradient-to-br from-[#2F5D34] to-[#1D3E21] p-5 text-white shadow-sm flex flex-col justify-between gap-4">
        <div>
            <div class="flex items-center justify-between gap-2">
                <span class="text-xs font-bold uppercase tracking-wide text-[#D7E9B9]">Surplus Terselamatkan</span>
                <span class="material-symbols-outlined text-[#A7C957]">eco</span>
            </div>
            <p class="mt-2 text-3xl font-extrabold">
                {{ number_format($surplus['totalPorsi'], 0, ',', '.') }}
                <span class="text-base font-semibold text-[#D7E9B9]">Porsi</span>
            </p>
            @if ($surplus['totalBeratKg'] > 0)
                <p class="mt-1 text-xs font-semibold text-[#D7E9B9]">
                    Estimasi berat: {{ number_format($surplus['totalBeratKg'], 2, ',', '.') }} kg
                </p>
            @else
                <p class="mt-1 text-xs font-semibold text-[#D7E9B9]">
                    Dihitung dari pesanan berstatus selesai
                </p>
            @endif
        </div>

        <div class="space-y-2 rounded-2xl bg-white/10 p-3 text-xs backdrop-blur-xs">
            <div class="flex items-center justify-between">
                <span class="text-[#E9F3D8]">Makanan (Konsumsi Manusia)</span>
                <span class="font-extrabold">{{ number_format($rincian['makanan'], 0, ',', '.') }} porsi</span>
            </div>
            <div class="flex items-center justify-between">
                <span class="text-[#E9F3D8]">Olahan Dapur</span>
                <span class="font-extrabold">{{ number_format($rincian['olahanDapur'], 0, ',', '.') }} porsi</span>
            </div>
            <div class="flex items-center justify-between text-[11px] text-[#D7E9B9]/85 pt-1 border-t border-white/15">
                <span>Pakan Ternak: {{ number_format($rincian['pakanTernak'], 0, ',', '.') }} porsi</span>
                <span>Pupuk/Kompos: {{ number_format($rincian['pupukKompos'], 0, ',', '.') }} porsi</span>
            </div>
        </div>
    </article>
</div>
