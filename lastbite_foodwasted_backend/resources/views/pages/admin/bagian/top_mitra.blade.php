@php
    $topMitra = $statistik['topMitra'];
@endphp

<section class="rounded-3xl bg-white p-6 shadow-sm border border-[#A7C957]/25">
    <div class="flex items-center justify-between gap-2 mb-4">
        <div>
            <h2 class="text-lg font-extrabold text-[#1D3E21]">Top 5 Mitra</h2>
            <p class="text-xs text-[#4E7554]">Berdasarkan nilai transaksi selesai pada periode {{ strtolower($filter['label']) }}</p>
        </div>
        <a href="{{ route('admin.mitra') }}" class="text-xs font-bold text-[#2F5D34] hover:underline">Lihat semua</a>
    </div>

    @if ($topMitra->isEmpty())
        <div class="rounded-2xl bg-[#F8F6F2] p-6 text-center text-xs font-semibold text-[#4E7554]">
            Belum ada transaksi selesai untuk menampilkan peringkat mitra pada periode ini.
        </div>
    @else
        <div class="divide-y divide-[#F1F3EF]">
            @foreach ($topMitra as $index => $mitra)
                <div class="flex items-center justify-between gap-4 py-3 first:pt-1 last:pb-1">
                    <div class="flex items-center gap-3 min-w-0">
                        <span class="grid h-7 w-7 shrink-0 place-items-center rounded-full text-xs font-extrabold
                            {{ $index === 0 ? 'bg-[#A7C957] text-[#1D3E21]' : 'bg-[#F3F6EC] text-[#4E7554]' }}">
                            {{ $index + 1 }}
                        </span>

                        @if (!empty($mitra->foto_url))
                            <img src="{{ $mitra->foto_url }}" alt="{{ $mitra->nama_usaha }}"
                                 class="h-10 w-10 shrink-0 rounded-xl object-cover border border-[#A7C957]/30">
                        @else
                            <div class="grid h-10 w-10 shrink-0 place-items-center rounded-xl bg-[#A7C957]/30 text-xs font-extrabold text-[#2F5D34]">
                                {{ strtoupper(mb_substr($mitra->nama_usaha ?? 'M', 0, 2)) }}
                            </div>
                        @endif

                        <div class="min-w-0">
                            <p class="truncate text-sm font-extrabold text-[#1D3E21]">{{ $mitra->nama_usaha }}</p>
                            <p class="truncate text-xs text-[#4E7554]">
                                {{ (int) $mitra->jumlah_pesanan }} pesanan • {{ (int) $mitra->total_porsi }} porsi
                            </p>
                        </div>
                    </div>

                    <div class="text-right shrink-0">
                        <p class="text-sm font-extrabold text-[#2F5D34]">
                            Rp {{ number_format($mitra->total_transaksi, 0, ',', '.') }}
                        </p>
                        <p class="text-[11px] font-semibold text-[#4E7554]">
                            Admin: Rp {{ number_format($mitra->total_biaya_admin, 0, ',', '.') }}
                        </p>
                    </div>
                </div>
            @endforeach
        </div>
    @endif
</section>
