@php
    $periodeAktif = $filter['periode'];
    $queryEkspor = array_filter([
        'periode' => $periodeAktif,
        'dari'    => $periodeAktif === 'custom' ? $filter['dari'] : null,
        'sampai'  => $periodeAktif === 'custom' ? $filter['sampai'] : null,
    ]);
    $ringkasan = $statistik['ringkasan'];
@endphp

<section class="rounded-3xl bg-white p-6 shadow-sm border border-[#A7C957]/30 space-y-5"
         x-data="{ tampilCustom: {{ $periodeAktif === 'custom' ? 'true' : 'false' }} }">

    {{-- 1. Sapaan & Ringkasan + Tombol Ekspor CSV --}}
    <div class="flex flex-col lg:flex-row lg:items-center lg:justify-between gap-4">
        <div>
            <div class="inline-flex items-center gap-2 rounded-full bg-[#A7C957]/25 px-3 py-1 text-xs font-bold text-[#2F5D34] mb-2">
                <span class="h-2 w-2 rounded-full bg-[#2F5D34]"></span>
                Laporan &amp; Statistik Surplus (US-16)
            </div>
            <h1 class="text-2xl sm:text-3xl font-extrabold text-[#1D3E21] tracking-tight">
                Selamat pagi, Admin Lastbite
            </h1>
            <p class="mt-1 text-sm text-[#4E7554]">
                Menampilkan ringkasan transaksi dan penyelamatan surplus pangan untuk periode
                <span class="font-bold text-[#2F5D34]">{{ strtolower($filter['label']) }}</span>
                ({{ number_format($ringkasan['jumlahPesananSelesai'], 0, ',', '.') }} pesanan selesai dari total {{ number_format($ringkasan['totalSemuaPesanan'], 0, ',', '.') }} pesanan).
            </p>
        </div>

        <div class="flex flex-wrap items-center gap-3 shrink-0">
            <div class="rounded-2xl bg-[#F4F8EC] border border-[#A7C957]/40 px-4 py-2.5">
                <p class="text-[11px] font-bold uppercase tracking-wide text-[#4E7554]">Mitra Aktif</p>
                <p class="text-base font-extrabold text-[#2F5D34]">
                    {{ number_format($ringkasan['mitraAktif'], 0, ',', '.') }} Toko
                    <span class="text-xs font-semibold text-[#4E7554]">• Terverifikasi</span>
                </p>
            </div>

            <a href="{{ route('admin.laporan.ekspor', $queryEkspor) }}"
               class="inline-flex items-center gap-2 rounded-2xl bg-[#2F5D34] px-5 py-3 text-sm font-bold text-white shadow-sm hover:bg-[#234927] transition">
                <span class="material-symbols-outlined text-[19px]">download</span>
                Ekspor CSV
            </a>
        </div>
    </div>

    {{-- 2. Filter Periode --}}
    <div class="pt-4 border-t border-[#A7C957]/25 space-y-3">
        <div class="flex flex-wrap items-center gap-2">
            <span class="text-xs font-bold uppercase tracking-wider text-[#4E7554] mr-1">Periode:</span>

            @foreach ($opsiPeriode as $kode => $label)
                @if ($kode === 'custom')
                    <button type="button"
                            @click="tampilCustom = !tampilCustom"
                            class="inline-flex items-center gap-1.5 rounded-full px-4 py-2 text-xs font-bold transition cursor-pointer
                            {{ $periodeAktif === 'custom' ? 'bg-[#2F5D34] text-white shadow-sm' : 'bg-[#F3F6EC] text-[#2F5D34] hover:bg-[#A7C957]/30' }}">
                        <span class="material-symbols-outlined text-[15px]">date_range</span>
                        {{ $label }}
                    </button>
                @else
                    <a href="{{ route('admin.dashboard', ['periode' => $kode]) }}"
                       class="rounded-full px-4 py-2 text-xs font-bold transition
                       {{ $periodeAktif === $kode ? 'bg-[#A7C957] text-[#1D3E21] shadow-sm' : 'bg-[#F3F6EC] text-[#2F5D34] hover:bg-[#A7C957]/30' }}">
                        {{ $label }}
                    </a>
                @endif
            @endforeach
        </div>

        {{-- Form Tanggal Custom --}}
        <form x-cloak x-show="tampilCustom" x-transition
              action="{{ route('admin.dashboard') }}" method="GET"
              class="flex flex-wrap items-end gap-3 rounded-2xl bg-[#F8F6F2] p-4 border border-[#A7C957]/30">
            <input type="hidden" name="periode" value="custom">

            <div>
                <label for="input-dari" class="block text-xs font-bold text-[#4E7554] mb-1">Tanggal Awal</label>
                <input id="input-dari" type="date" name="dari" value="{{ $filter['dari'] }}" required
                       class="rounded-xl border border-[#A7C957]/40 bg-white px-3 py-2 text-xs font-bold text-[#2F5D34] focus:border-[#2F5D34] focus:outline-none">
            </div>

            <div>
                <label for="input-sampai" class="block text-xs font-bold text-[#4E7554] mb-1">Tanggal Akhir</label>
                <input id="input-sampai" type="date" name="sampai" value="{{ $filter['sampai'] }}" required
                       class="rounded-xl border border-[#A7C957]/40 bg-white px-3 py-2 text-xs font-bold text-[#2F5D34] focus:border-[#2F5D34] focus:outline-none">
            </div>

            <button type="submit"
                    class="inline-flex items-center gap-1.5 rounded-xl bg-[#2F5D34] px-4 py-2 text-xs font-bold text-white hover:bg-[#234927] transition cursor-pointer">
                <span class="material-symbols-outlined text-[16px]">filter_alt</span>
                Terapkan Filter
            </button>
        </form>

        @if (! empty($filter['pesanError']))
            <div class="flex items-center gap-2 rounded-2xl bg-red-50 border border-red-200 px-4 py-3 text-xs font-bold text-red-700">
                <span class="material-symbols-outlined text-[18px]">error</span>
                <span>{{ $filter['pesanError'] }}</span>
            </div>
        @endif
    </div>
</section>
