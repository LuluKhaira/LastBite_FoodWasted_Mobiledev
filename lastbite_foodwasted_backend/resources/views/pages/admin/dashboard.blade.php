@extends('layout.admin')

@section('title', 'Dashboard Laporan & Surplus')

@section('content')
<div class="space-y-6"
     x-data="{
        open: false,
        doc: null,
        openDoc(d) { this.doc = d; this.open = true; },
        closeDoc() { this.open = false; },
        tab: '{{ request('tab') === 'anomali' ? 'anomali' : 'mitra' }}',
        selected: @js($selectedId),
        urgent: @js($details->where('urgent', true)->pluck('id')->values()),
        pickMitra(id) {
            this.tab = 'mitra';
            this.selected = id;
            const url = new URL(window.location.href);
            url.searchParams.set('mitra', id);
            history.replaceState(null, '', url.toString());
            this.$nextTick(() => {
                this.$refs.panel?.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
            });
        }
     }">

    @if (session('status'))
        <div class="flex items-center gap-2 rounded-2xl bg-[#A7C957]/30 px-5 py-3 text-sm font-bold text-[#2F5D34]">
            <span class="material-symbols-outlined">check_circle</span> {{ session('status') }}
        </div>
    @endif

    @if ($errors->any())
        <div class="flex items-center gap-2 rounded-2xl bg-red-100 px-5 py-3 text-sm font-bold text-red-700">
            <span class="material-symbols-outlined">error</span> {{ $errors->first() }}
        </div>
    @endif

    {{-- 1 & 2: Sapaan, Filter Periode, dan Ekspor Laporan --}}
    @include('pages.admin.bagian.filter_periode')

    {{-- Grid Utama: Laporan & Statistik (Kiri/Utama) + Antrean & Moderasi (Kanan/Ringkas) --}}
    <div class="grid grid-cols-1 xl:grid-cols-12 gap-6 items-start">
        <div class="xl:col-span-8 space-y-6">
            {{-- 3, 4, 5: Kartu Total Transaksi, Pendapatan Biaya Admin, Surplus Terselamatkan --}}
            @include('pages.admin.bagian.kartu_ringkasan')

            {{-- 6: Komposisi Kategori (Donut) & Status Pesanan --}}
            @include('pages.admin.bagian.grafik_laporan')

            {{-- 7: Tabel Laporan Transaksi --}}
            @include('pages.admin.bagian.laporan_transaksi')

            {{-- 8: Top 5 Mitra --}}
            @include('pages.admin.bagian.top_mitra')
        </div>

        <aside class="xl:col-span-4">
            {{-- 9: Antrean Peninjauan, Panel Moderasi, Aktivitas Terkini --}}
            @include('pages.admin.bagian.panel_moderasi_kanan')
        </aside>
    </div>

    {{-- Popup Dokumen Verifikasi Mitra --}}
    <div x-cloak x-show="open"
         x-transition.opacity
         x-effect="document.body.classList.toggle('overflow-hidden', open)"
         @keydown.escape.window="closeDoc()"
         class="fixed inset-0 z-50 flex items-center justify-center p-4 sm:p-8"
         role="dialog" aria-modal="true">
        <div @click="closeDoc()" class="absolute inset-0 bg-[#2F5D34]/60 backdrop-blur-sm"></div>

        <div class="relative flex max-h-full w-full max-w-3xl flex-col overflow-hidden rounded-3xl bg-white shadow-2xl">
            <div class="flex items-center justify-between gap-4 border-b border-[#A7C957]/30 px-6 py-4">
                <div class="min-w-0 leading-tight">
                    <p class="text-xs font-bold uppercase tracking-wide text-[#4E7554]" x-text="doc?.desc"></p>
                    <p class="truncate text-base font-extrabold" x-text="doc?.name"></p>
                </div>
                <div class="flex shrink-0 items-center gap-2">
                    <a :href="doc?.url" target="_blank" rel="noopener"
                       class="hidden items-center gap-1 rounded-full bg-[#A7C957]/25 px-4 py-2 text-xs font-bold text-[#2F5D34] transition hover:bg-[#A7C957]/40 sm:flex">
                        <span class="material-symbols-outlined">open_in_new</span> Tab baru
                    </a>
                    <button type="button" @click="closeDoc()" title="Tutup"
                            class="grid h-10 w-10 place-items-center rounded-full bg-[#A7C957]/25 text-[#2F5D34] transition hover:bg-[#A7C957]/40 cursor-pointer">
                        <span class="material-symbols-outlined">close</span>
                    </button>
                </div>
            </div>
            <div class="min-h-0 flex-1 overflow-auto bg-[#F8F6F2]">
                <template x-if="open && doc && doc.pdf">
                    <iframe :src="doc.url" class="h-[70vh] w-full" title="Dokumen"></iframe>
                </template>
                <template x-if="open && doc && !doc.pdf">
                    <img :src="doc.url" :alt="doc.name" class="mx-auto max-h-[70vh] w-auto object-contain p-4">
                </template>
            </div>
        </div>
    </div>
</div>
@endsection

@push('scripts')
<script src="https://cdn.jsdelivr.net/npm/chart.js@4.4.7/dist/chart.umd.min.js"></script>
<script>
document.addEventListener('DOMContentLoaded', () => {
    if (typeof Chart === 'undefined') return;

    const tren = @json($statistik['tren']);
    const komposisi = @json($statistik['surplus']['komposisiKategori']->values());
    const warnaPalette = ['#2F5D34', '#A7C957', '#FFB07C', '#4E7554', '#7FB069', '#D97706'];

    const formatRp = (val) => 'Rp ' + Number(val || 0).toLocaleString('id-ID');

    const elBar = document.getElementById('grafikTrenTransaksi');
    if (elBar && tren.adaData) {
        new Chart(elBar, {
            type: 'bar',
            data: {
                labels: tren.labels,
                datasets: [{
                    label: 'Total Transaksi',
                    data: tren.transaksi,
                    backgroundColor: '#A7C957',
                    hoverBackgroundColor: '#2F5D34',
                    borderRadius: 6,
                    maxBarThickness: 24,
                }]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                plugins: {
                    legend: { display: false },
                    tooltip: {
                        callbacks: {
                            label: (ctx) => formatRp(ctx.parsed.y)
                        }
                    }
                },
                scales: {
                    x: {
                        grid: { display: false },
                        ticks: { maxTicksLimit: 6, font: { size: 10 } }
                    },
                    y: {
                        beginAtZero: true,
                        grid: { color: '#EEF2E6' },
                        ticks: {
                            maxTicksLimit: 4,
                            font: { size: 10 },
                            callback: (v) => v >= 1000 ? (v / 1000) + 'rb' : v
                        }
                    }
                }
            }
        });
    }

    const elLine = document.getElementById('grafikTrenBiayaAdmin');
    if (elLine && tren.adaData) {
        new Chart(elLine, {
            type: 'line',
            data: {
                labels: tren.labels,
                datasets: [{
                    label: 'Biaya Admin',
                    data: tren.biayaAdmin,
                    borderColor: '#D97706',
                    backgroundColor: 'rgba(255, 176, 124, 0.25)',
                    fill: true,
                    tension: 0.35,
                    pointRadius: 2.5,
                    pointBackgroundColor: '#D97706',
                }]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                plugins: {
                    legend: { display: false },
                    tooltip: {
                        callbacks: {
                            label: (ctx) => formatRp(ctx.parsed.y)
                        }
                    }
                },
                scales: {
                    x: {
                        grid: { display: false },
                        ticks: { maxTicksLimit: 6, font: { size: 10 } }
                    },
                    y: {
                        beginAtZero: true,
                        grid: { color: '#FDF0E4' },
                        ticks: {
                            maxTicksLimit: 4,
                            font: { size: 10 },
                            callback: (v) => v >= 1000 ? (v / 1000) + 'rb' : v
                        }
                    }
                }
            }
        });
    }

    const elDonut = document.getElementById('grafikKomposisiKategori');
    if (elDonut && Array.isArray(komposisi) && komposisi.length > 0) {
        new Chart(elDonut, {
            type: 'doughnut',
            data: {
                labels: komposisi.map((k) => k.nama),
                datasets: [{
                    data: komposisi.map((k) => k.porsi),
                    backgroundColor: komposisi.map((_, i) => warnaPalette[i % warnaPalette.length]),
                    borderWidth: 2,
                    borderColor: '#FFFFFF',
                }]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                cutout: '64%',
                plugins: {
                    legend: { display: false },
                    tooltip: {
                        callbacks: {
                            label: (ctx) => `${ctx.label}: ${ctx.parsed} porsi`
                        }
                    }
                }
            }
        });
    }
});
</script>
@endpush
