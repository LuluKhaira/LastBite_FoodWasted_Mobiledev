@extends('layout.admin')

@section('title', 'Pesanan Mitra')

@section('content')
<div class="space-y-6" x-data="{
    showModal: false,
    selectedMitra: null,
    modalStatusFilter: 'semua',
    modalDateFilter: '',
    setStatus(st) {
        this.modalStatusFilter = st;
        if (st !== 'selesai') {
            this.modalDateFilter = '';
        }
    },
    openModal(mitra) {
        this.selectedMitra = mitra;
        this.modalStatusFilter = 'semua';
        this.modalDateFilter = '';
        this.showModal = true;
        document.body.classList.add('overflow-hidden');
    },
    closeModal() {
        this.showModal = false;
        this.selectedMitra = null;
        document.body.classList.remove('overflow-hidden');
    },
    getAvailableDates() {
        if (!this.selectedMitra || !this.selectedMitra.pesanans) return [];
        const dates = [];
        this.selectedMitra.pesanans.filter(p => p.status === 'selesai').forEach(p => {
            if (p.tanggal_iso && !dates.includes(p.tanggal_iso)) {
                dates.push(p.tanggal_iso);
            }
        });
        return dates.sort().reverse();
    },
    getDateLabel(isoDate) {
        if (!this.selectedMitra || !this.selectedMitra.pesanans) return isoDate;
        const found = this.selectedMitra.pesanans.find(p => p.tanggal_iso === isoDate);
        return found ? found.tanggal : isoDate;
    },
    getDateCount(isoDate) {
        if (!this.selectedMitra || !this.selectedMitra.pesanans) return 0;
        return this.selectedMitra.pesanans.filter(p => p.status === 'selesai' && p.tanggal_iso === isoDate).length;
    },
    getFilteredPesanans() {
        if (!this.selectedMitra || !this.selectedMitra.pesanans) return [];
        return this.selectedMitra.pesanans.filter(p => {
            const matchStatus = (this.modalStatusFilter === 'semua') || (p.status === this.modalStatusFilter);
            const matchDate = (this.modalStatusFilter !== 'selesai' || !this.modalDateFilter) || (p.tanggal_iso === this.modalDateFilter);
            return matchStatus && matchDate;
        });
    },
    getCount(st) {
        if (!this.selectedMitra || !this.selectedMitra.pesanans) return 0;
        let list = this.selectedMitra.pesanans;
        if (st === 'selesai' && this.modalDateFilter) {
            list = list.filter(p => p.tanggal_iso === this.modalDateFilter);
        }
        if (st === 'semua') return list.length;
        return list.filter(p => p.status === st).length;
    }
}">
    {{-- Header & Pencarian --}}
    <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
            <h1 class="text-2xl font-extrabold text-[#2F5D34]">Pesanan Berdasarkan Mitra</h1>
            <p class="text-sm text-[#4E7554] mt-1">Pantau pesanan pengguna yang masuk ke masing-masing akun mitra serta rincian pembeli dan tanggalnya.</p>
        </div>
        <form action="" method="GET" class="relative w-full sm:w-72">
            @if(request('filter'))
                <input type="hidden" name="filter" value="{{ request('filter') }}">
            @endif
            <span class="material-symbols-outlined absolute left-3 top-1/2 -translate-y-1/2 text-[#4E7554]">search</span>
            <input type="text" name="q" value="{{ request('q') }}" placeholder="Cari mitra, pembeli, kode..."
                   class="w-full rounded-full border-0 bg-white py-2 pl-10 pr-4 text-sm shadow-sm focus:ring-2 focus:ring-[#A7C957]">
        </form>
    </div>

    {{-- Filter Tab --}}
    <div class="flex flex-wrap items-center gap-2">
        <a href="{{ route('admin.pesanan', ['filter' => 'semua', 'q' => request('q')]) }}"
           class="rounded-full px-4 py-2 text-xs font-bold transition {{ ($statusFilter ?? 'semua') === 'semua' ? 'bg-[#A7C957] text-[#2F5D34] shadow-sm' : 'bg-[#A7C957]/20 text-[#2F5D34] hover:bg-[#A7C957]/40' }}">
            Semua Mitra ({{ $counts['semua'] ?? count($mitras) }})
        </a>
        <a href="{{ route('admin.pesanan', ['filter' => 'ada_pesanan', 'q' => request('q')]) }}"
           class="rounded-full px-4 py-2 text-xs font-bold transition {{ ($statusFilter ?? '') === 'ada_pesanan' ? 'bg-[#A7C957] text-[#2F5D34] shadow-sm' : 'bg-[#A7C957]/20 text-[#2F5D34] hover:bg-[#A7C957]/40' }}">
            Ada Pesanan ({{ $counts['ada_pesanan'] ?? 0 }})
        </a>
        <a href="{{ route('admin.pesanan', ['filter' => 'tanpa_pesanan', 'q' => request('q')]) }}"
           class="rounded-full px-4 py-2 text-xs font-bold transition {{ ($statusFilter ?? '') === 'tanpa_pesanan' ? 'bg-[#A7C957] text-[#2F5D34] shadow-sm' : 'bg-[#A7C957]/20 text-[#2F5D34] hover:bg-[#A7C957]/40' }}">
            Tanpa Pesanan ({{ $counts['tanpa_pesanan'] ?? 0 }})
        </a>
    </div>

    {{-- Tabel Mitra & Pesanan --}}
    <div class="rounded-3xl bg-white shadow-sm overflow-hidden">
        <div class="overflow-x-auto">
            <table class="w-full min-w-[700px] text-left text-sm">
                <thead class="bg-[#A7C957]/20 text-xs font-bold uppercase tracking-wide text-[#4E7554]">
                    <tr>
                        <th class="px-6 py-4">Mitra / Toko</th>
                        <th class="px-6 py-4">Kontak</th>
                        <th class="px-6 py-4 text-center">Aksi</th>
                    </tr>
                </thead>
                <tbody>
                    @forelse($mitras as $mitra)
                        @php
                            $pesananCount = $mitra->pesanan->count();

                            $pesanansData = $mitra->pesanan->map(function ($order) {
                                $t = ($order->created_at ?? now())->timezone('Asia/Jakarta')->locale('id');
                                $waktuFormatted = $t->translatedFormat('d M Y, H:i') . ' WIB';
                                $tanggalFormatted = $t->translatedFormat('d M Y');
                                $tanggalIso = $t->format('Y-m-d');

                                $tSelesai = ($order->diambil_at ?? $order->updated_at ?? $order->created_at)?->timezone('Asia/Jakarta')->locale('id');
                                $waktuSelesaiFormatted = $tSelesai ? ($tSelesai->translatedFormat('d M Y, H:i') . ' WIB') : $waktuFormatted;
                                $tanggalSelesaiFormatted = $tSelesai ? $tSelesai->translatedFormat('d M Y') : $tanggalFormatted;
                                $tanggalSelesaiIso = $tSelesai ? $tSelesai->format('Y-m-d') : $tanggalIso;

                                $statusEnum = strtolower(trim($order->status ?? 'menunggu'));
                                $statusBayar = strtolower(trim($order->status_bayar ?? 'belum'));

                                if ($statusEnum === 'selesai') {
                                    $statusLabel = 'Selesai (Sudah Diambil)';
                                    $statusKet = 'Pesanan telah diambil oleh pembeli dan transaksi selesai.';
                                    $statusClass = 'bg-green-50 text-green-800 border-green-200';
                                    $statusIcon = 'check_circle';
                                } elseif ($statusEnum === 'siap') {
                                    $statusLabel = 'Siap Diambil oleh Pembeli';
                                    $statusKet = 'Makanan sudah selesai disiapkan mitra dan siap diambil oleh pembeli.' . ($order->kode_ambil ? ' (Kode Ambil: ' . $order->kode_ambil . ')' : '');
                                    $statusClass = 'bg-blue-50 text-blue-800 border-blue-200';
                                    $statusIcon = 'takeout_dining';
                                } elseif ($statusEnum === 'dibatalkan') {
                                    $statusLabel = 'Pesanan Dibatalkan';
                                    $statusKet = 'Pesanan ini dibatalkan.';
                                    $statusClass = 'bg-red-50 text-red-800 border-red-200';
                                    $statusIcon = 'cancel';
                                } else {
                                    if ($statusBayar === 'lunas' || (int) $order->total <= 0) {
                                        $statusLabel = 'Sedang Disiapkan Mitra';
                                        $statusKet = 'Mitra sedang mengonfirmasi dan menyiapkan paket pesanan ini.';
                                        $statusClass = 'bg-amber-50 text-amber-800 border-amber-200';
                                        $statusIcon = 'soup_kitchen';
                                    } else {
                                        $statusLabel = 'Menunggu Pembayaran Pembeli';
                                        $statusKet = 'Pembeli belum menyelesaikan pembayaran untuk pesanan ini.';
                                        $statusClass = 'bg-yellow-50 text-yellow-800 border-yellow-200';
                                        $statusIcon = 'hourglass_top';
                                    }
                                }

                                return [
                                    'id' => $order->id,
                                    'kode' => $order->kode,
                                    'waktu' => $waktuFormatted,
                                    'tanggal' => $tanggalFormatted,
                                    'tanggal_iso' => $tanggalIso,
                                    'waktu_selesai' => $waktuSelesaiFormatted,
                                    'tanggal_selesai' => $tanggalSelesaiFormatted,
                                    'tanggal_selesai_iso' => $tanggalSelesaiIso,
                                    'pembeli_nama' => $order->user->name ?? 'Pelanggan',
                                    'pembeli_kontak' => $order->user?->no_hp ?? ($order->user?->nama_pengguna ? '@' . $order->user->nama_pengguna : $order->user?->email) ?? '-',
                                    'produk' => $order->produk,
                                    'qty' => $order->qty,
                                    'harga_satuan' => number_format($order->harga_satuan, 0, ',', '.'),
                                    'biaya_layanan' => number_format($order->biaya_layanan ?? 2000, 0, ',', '.'),
                                    'total' => number_format($order->total, 0, ',', '.'),
                                    'skema_harga' => $order->skema_harga ?? 'diskon',
                                    'metode' => $order->metode ?? 'QRIS',
                                    'status_bayar' => $order->status_bayar ?? 'belum',
                                    'status' => $statusEnum,
                                    'status_label' => $statusLabel,
                                    'status_ket' => $statusKet,
                                    'status_class' => $statusClass,
                                    'status_icon' => $statusIcon,
                                    'catatan' => $order->catatan ?? '-',
                                ];
                            })->values();
                        @endphp

                        <tr class="border-t border-[#A7C957]/15 hover:bg-[#F8F6F2] transition">
                            {{-- Mitra Info --}}
                            <td class="px-6 py-4">
                                <div class="flex items-center gap-3">
                                    @php $fotoMitraUrl = $mitra->fotoProfilUrl(); @endphp
                                    @if($fotoMitraUrl)
                                        <img src="{{ $fotoMitraUrl }}" alt="{{ $mitra->nama_usaha ?? 'Mitra' }}"
                                             class="h-10 w-10 shrink-0 rounded-xl object-cover border border-[#A7C957]/40 bg-[#A7C957]/20">
                                    @else
                                        <div class="grid h-10 w-10 shrink-0 place-items-center rounded-xl bg-[#A7C957] font-extrabold text-[#2F5D34]">
                                            {{ strtoupper(substr($mitra->nama_usaha ?? 'MI', 0, 2)) }}
                                        </div>
                                    @endif
                                    <div>
                                        <p class="font-extrabold text-[#2F5D34]">{{ $mitra->nama_usaha ?? 'Tanpa Nama' }}</p>
                                        <p class="text-xs text-[#4E7554] truncate max-w-sm">{{ $mitra->alamat ?? '-' }}</p>
                                    </div>
                                </div>
                            </td>

                            {{-- Kontak --}}
                            <td class="px-6 py-4 font-semibold text-gray-700">
                                @if($mitra->no_whatsapp)
                                    <a href="https://wa.me/{{ preg_replace('/^0/', '62', $mitra->no_whatsapp) }}" target="_blank"
                                       class="text-blue-600 hover:underline flex items-center gap-1">
                                        <span>{{ $mitra->no_whatsapp }}</span>
                                        <span class="material-symbols-outlined text-xs">open_in_new</span>
                                    </a>
                                @else
                                    <span class="text-gray-400">-</span>
                                @endif
                            </td>

                            {{-- Aksi --}}
                            <td class="px-6 py-4 text-center">
                                @if($pesananCount > 0)
                                    <button type="button"
                                            @click="openModal({
                                                nama: '{{ addslashes($mitra->nama_usaha ?? 'Tanpa Nama') }}',
                                                alamat: '{{ addslashes($mitra->alamat ?? '-') }}',
                                                wa: '{{ $mitra->no_whatsapp ?? '-' }}',
                                                pesanans: @js($pesanansData)
                                            })"
                                            class="inline-flex items-center gap-1.5 rounded-xl bg-[#2F5D34] px-4 py-2 text-xs font-bold text-white hover:bg-[#235139] transition shadow-sm">
                                        <span class="material-symbols-outlined text-[16px]">visibility</span>
                                        Lihat Pesanan ({{ $pesananCount }})
                                    </button>
                                @else
                                    <span class="text-xs text-gray-400 italic">Belum Ada Pesanan</span>
                                @endif
                            </td>
                        </tr>
                    @empty
                        <tr>
                            <td colspan="3" class="px-6 py-12 text-center text-[#4E7554]">
                                Belum ada data mitra aktif.
                            </td>
                        </tr>
                    @endforelse
                </tbody>
            </table>
        </div>
    </div>

    {{-- ================= MODAL DETAIL PESANAN MITRA ================= --}}
    <div x-cloak x-show="showModal" class="fixed inset-0 z-50 flex items-center justify-center p-4 sm:p-8" role="dialog" aria-modal="true">
        {{-- Backdrop --}}
        <div x-show="showModal" 
             x-transition:enter="transition ease-out duration-300" 
             x-transition:enter-start="opacity-0" 
             x-transition:enter-end="opacity-100" 
             x-transition:leave="transition ease-in duration-200" 
             x-transition:leave-start="opacity-100" 
             x-transition:leave-end="opacity-0" 
             @click="closeModal()" 
             class="absolute inset-0 bg-[#10260F]/60 backdrop-blur-sm"></div>

        {{-- Konten Modal --}}
        <div x-show="showModal" 
             x-transition:enter="transition ease-out duration-300" 
             x-transition:enter-start="opacity-0 translate-y-4 scale-95" 
             x-transition:enter-end="opacity-100 translate-y-0 scale-100" 
             x-transition:leave="transition ease-in duration-200" 
             x-transition:leave-start="opacity-100 translate-y-0 scale-100" 
             x-transition:leave-end="opacity-0 translate-y-4 scale-95" 
             class="relative w-full max-w-4xl max-h-[90vh] flex flex-col overflow-hidden rounded-3xl bg-white shadow-2xl">

            {{-- Header Modal --}}
            <div class="flex items-start justify-between border-b border-gray-100 p-6 bg-gradient-to-r from-white to-[#F8F6F2]">
                <div class="flex gap-4">
                    <div class="grid h-12 w-12 shrink-0 place-items-center rounded-2xl bg-[#A7C957] font-extrabold text-xl text-[#2F5D34]">
                        <span class="material-symbols-outlined text-2xl">receipt_long</span>
                    </div>
                    <div>
                        <div class="flex items-center gap-2">
                            <h3 class="text-xl font-extrabold text-[#2F5D34]" x-text="selectedMitra?.nama"></h3>
                            <span class="rounded-full bg-[#A7C957]/30 px-2.5 py-0.5 text-[11px] font-extrabold text-[#2F5D34]"
                                  x-text="(selectedMitra?.pesanans?.length || 0) + ' Pesanan Masuk'"></span>
                        </div>
                        <p class="text-xs text-[#4E7554] mt-0.5">
                            <span x-text="selectedMitra?.alamat"></span> • WA: <span x-text="selectedMitra?.wa"></span>
                        </p>
                    </div>
                </div>
                <button @click="closeModal()" class="text-gray-400 hover:text-gray-600 transition">
                    <span class="material-symbols-outlined">close</span>
                </button>
            </div>

            {{-- Panel Kontrol Filter di dalam Modal (Status & Tanggal) --}}
            <div class="px-6 py-3.5 bg-gray-50/90 border-b border-gray-100 space-y-2.5">
                {{-- Filter Pilihan Status Pesanan --}}
                <div class="flex flex-wrap items-center gap-2">
                    <span class="text-xs font-bold text-[#4E7554] mr-1">Status:</span>

                    <button type="button" @click="setStatus('semua')"
                            :class="modalStatusFilter === 'semua' ? 'bg-[#2F5D34] text-white shadow-sm' : 'bg-white text-gray-700 hover:bg-gray-100 border border-gray-200'"
                            class="px-3 py-1 rounded-xl text-xs font-bold transition flex items-center gap-1.5">
                        <span>Semua Status</span>
                        <span class="px-1.5 py-0.2 rounded-full text-[10px]"
                              :class="modalStatusFilter === 'semua' ? 'bg-white/20 text-white' : 'bg-gray-100 text-gray-600'"
                              x-text="getCount('semua')"></span>
                    </button>

                    <button type="button" @click="setStatus('menunggu')"
                            :class="modalStatusFilter === 'menunggu' ? 'bg-amber-600 text-white shadow-sm' : 'bg-white text-amber-800 hover:bg-amber-50 border border-amber-200'"
                            class="px-3 py-1 rounded-xl text-xs font-bold transition flex items-center gap-1.5">
                        <span>Menunggu / Diproses</span>
                        <span class="px-1.5 py-0.2 rounded-full text-[10px]"
                              :class="modalStatusFilter === 'menunggu' ? 'bg-white/20 text-white' : 'bg-amber-100 text-amber-800'"
                              x-text="getCount('menunggu')"></span>
                    </button>

                    <button type="button" @click="setStatus('siap')"
                            :class="modalStatusFilter === 'siap' ? 'bg-blue-600 text-white shadow-sm' : 'bg-white text-blue-800 hover:bg-blue-50 border border-blue-200'"
                            class="px-3 py-1 rounded-xl text-xs font-bold transition flex items-center gap-1.5">
                        <span>Siap Diambil</span>
                        <span class="px-1.5 py-0.2 rounded-full text-[10px]"
                              :class="modalStatusFilter === 'siap' ? 'bg-white/20 text-white' : 'bg-blue-100 text-blue-800'"
                              x-text="getCount('siap')"></span>
                    </button>

                    <button type="button" @click="setStatus('selesai')"
                            :class="modalStatusFilter === 'selesai' ? 'bg-green-700 text-white shadow-sm' : 'bg-white text-green-800 hover:bg-green-50 border border-green-200'"
                            class="px-3 py-1 rounded-xl text-xs font-bold transition flex items-center gap-1.5">
                        <span>Selesai</span>
                        <span class="px-1.5 py-0.2 rounded-full text-[10px]"
                              :class="modalStatusFilter === 'selesai' ? 'bg-white/20 text-white' : 'bg-green-100 text-green-800'"
                              x-text="getCount('selesai')"></span>
                    </button>

                    <template x-if="getCount('dibatalkan') > 0">
                        <button type="button" @click="setStatus('dibatalkan')"
                                :class="modalStatusFilter === 'dibatalkan' ? 'bg-red-600 text-white shadow-sm' : 'bg-white text-red-800 hover:bg-red-50 border border-red-200'"
                                class="px-3 py-1 rounded-xl text-xs font-bold transition flex items-center gap-1.5">
                            <span>Dibatalkan</span>
                            <span class="px-1.5 py-0.2 rounded-full text-[10px]"
                                  :class="modalStatusFilter === 'dibatalkan' ? 'bg-white/20 text-white' : 'bg-red-100 text-red-800'"
                                  x-text="getCount('dibatalkan')"></span>
                        </button>
                    </template>
                </div>

                {{-- FILTER BERDASARKAN TANGGAL PESANAN: CUMAN DI STATUS SELESAI --}}
                <template x-if="modalStatusFilter === 'selesai'">
                    <div class="flex flex-wrap items-center justify-between gap-3 pt-2.5 border-t border-gray-200/70">
                        <div class="flex flex-wrap items-center gap-2">
                            <div class="flex items-center gap-1.5 text-xs font-bold text-green-900">
                                <span class="material-symbols-outlined text-[18px] text-green-700">calendar_month</span>
                                <span>Filter Tanggal Selesai:</span>
                            </div>

                            {{-- Dropdown Pilihan Tanggal --}}
                            <select x-model="modalDateFilter"
                                    class="rounded-xl border border-green-300 bg-white px-3 py-1 text-xs font-semibold text-gray-800 shadow-sm focus:border-[#A7C957] focus:ring-1 focus:ring-[#A7C957] outline-none">
                                <option value="">Semua Tanggal (<span x-text="getCount('selesai')"></span>)</option>
                                <template x-for="d in getAvailableDates()" :key="d">
                                    <option :value="d" x-text="getDateLabel(d) + ' (' + getDateCount(d) + ' pesanan)'"></option>
                                </template>
                            </select>

                            {{-- Datepicker Kalender Langsung --}}
                            <input type="date" x-model="modalDateFilter"
                                   title="Pilih tanggal pesanan lewat kalender"
                                   class="rounded-xl border border-green-300 bg-white px-2.5 py-1 text-xs text-gray-700 shadow-sm focus:border-[#A7C957] outline-none">

                            {{-- Tombol Reset Filter Tanggal --}}
                            <template x-if="modalDateFilter">
                                <button type="button" @click="modalDateFilter = ''"
                                        class="inline-flex items-center gap-1 rounded-lg bg-red-50 px-2 py-1 text-xs font-bold text-red-600 hover:bg-red-100 transition">
                                    <span class="material-symbols-outlined text-xs">close</span>
                                    Reset Tanggal
                                </button>
                            </template>
                        </div>

                        <div class="text-[11px] text-[#4E7554]">
                            Menampilkan <strong class="text-green-800 font-extrabold" x-text="getFilteredPesanans().length"></strong> pesanan selesai
                        </div>
                    </div>
                </template>

                <template x-if="modalStatusFilter !== 'selesai'">
                    <div class="pt-1 text-[11px] text-[#4E7554]">
                        Menampilkan <strong class="text-[#2F5D34] font-extrabold" x-text="getFilteredPesanans().length"></strong> pesanan
                    </div>
                </template>
            </div>

            {{-- Body Modal: Daftar Pesanan Sesuai Pilihan Filter Status & Tanggal --}}
            <div class="overflow-y-auto p-6 space-y-4">
                <template x-for="(order, idx) in getFilteredPesanans()" :key="order.id || idx">
                    <div class="rounded-2xl border border-gray-200 bg-white p-5 shadow-sm hover:shadow-md transition space-y-4">
                        {{-- Baris 1: Kode, Tanggal Pemesanan, & Status Bayar --}}
                        <div class="flex flex-wrap items-center justify-between gap-2 pb-3 border-b border-gray-100">
                            <div class="flex items-center gap-2">
                                <span class="rounded-lg bg-gray-100 px-2.5 py-1 text-xs font-black text-gray-800" x-text="order.kode"></span>
                                <span class="text-xs text-gray-400">•</span>
                                <span class="inline-flex items-center gap-1 text-xs font-semibold text-gray-600">
                                    <span class="material-symbols-outlined text-[15px] text-[#4E7554]">schedule</span>
                                    <span x-text="order.waktu"></span>
                                </span>
                            </div>
                            <div class="flex items-center gap-2">
                                <template x-if="order.status_bayar === 'lunas'">
                                    <span class="rounded-full bg-green-100 text-green-800 px-3 py-0.5 text-xs font-bold">Lunas</span>
                                </template>
                                <template x-if="order.status_bayar === 'gagal'">
                                    <span class="rounded-full bg-red-100 text-red-800 px-3 py-0.5 text-xs font-bold">Gagal</span>
                                </template>
                                <template x-if="order.status_bayar !== 'lunas' && order.status_bayar !== 'gagal'">
                                    <span class="rounded-full bg-yellow-100 text-yellow-800 px-3 py-0.5 text-xs font-bold">Belum Bayar</span>
                                </template>
                            </div>
                        </div>

                        {{-- Baris 2: Grid Rincian Pembeli & Produk --}}
                        <div class="grid grid-cols-1 sm:grid-cols-3 gap-4 text-xs">
                            {{-- Pembeli --}}
                            <div class="rounded-xl bg-gray-50 p-3">
                                <p class="text-[11px] font-bold text-[#4E7554] uppercase tracking-wide mb-1">Pembeli (User)</p>
                                <p class="font-extrabold text-sm text-[#2F5D34]" x-text="order.pembeli_nama"></p>
                                <p class="text-gray-600 mt-0.5" x-text="order.pembeli_kontak"></p>
                            </div>

                            {{-- Menu / Produk --}}
                            <div class="rounded-xl bg-gray-50 p-3">
                                <p class="text-[11px] font-bold text-[#4E7554] uppercase tracking-wide mb-1">Produk Dipesan</p>
                                <p class="font-extrabold text-sm text-[#2F5D34]" x-text="order.produk"></p>
                                <p class="text-gray-600 mt-0.5">
                                    <span x-text="order.qty"></span>x @ Rp <span x-text="order.harga_satuan"></span>
                                </p>
                            </div>

                            {{-- Total Biaya --}}
                            <div class="rounded-xl bg-gray-50 p-3">
                                <p class="text-[11px] font-bold text-[#4E7554] uppercase tracking-wide mb-1">Total Pembayaran</p>
                                <p class="font-extrabold text-sm text-red-600">Rp <span x-text="order.total"></span></p>
                                <p class="text-gray-500 mt-0.5">Metode: <span class="font-bold text-gray-700" x-text="order.metode"></span></p>
                            </div>
                        </div>

                        {{-- Baris 3: Status Terkini dari Mitra ("Sedang diapakan sama mitra") --}}
                        <div class="rounded-xl p-3.5 border flex items-start gap-3" :class="order.status_class">
                            <span class="material-symbols-outlined text-2xl shrink-0 mt-0.5" x-text="order.status_icon"></span>
                            <div class="flex-1">
                                <div class="flex items-center gap-2">
                                    <p class="text-xs font-extrabold uppercase tracking-wide" x-text="'Status: ' + order.status_label"></p>
                                </div>
                                <p class="text-xs mt-0.5 opacity-90" x-text="order.status_ket"></p>

                                <template x-if="order.catatan && order.catatan !== '-'">
                                    <p class="text-[11px] mt-1 italic text-gray-600">
                                        Catatan Pemesan: &quot;<span x-text="order.catatan"></span>&quot;
                                    </p>
                                </template>
                            </div>
                        </div>
                    </div>
                </template>

                {{-- Tampilan Kosong Jika Filter Status / Tanggal Tidak Memiliki Data --}}
                <template x-if="getFilteredPesanans().length === 0">
                    <div class="rounded-2xl bg-[#A7C957]/15 p-8 text-center text-sm text-[#4E7554]">
                        <span class="material-symbols-outlined text-4xl block mb-2 text-[#2F5D34]">event_busy</span>
                        <p class="font-extrabold text-[#2F5D34]">Tidak Ada Pesanan pada Filter Ini</p>
                        <p class="text-xs mt-1">
                            <template x-if="modalDateFilter">
                                <span>Tidak ditemukan pesanan pada tanggal <strong x-text="modalDateFilter"></strong>. Silakan pilih tanggal lain atau reset filter tanggal.</span>
                            </template>
                            <template x-if="!modalDateFilter">
                                <span>Tidak ada pesanan dengan status ini.</span>
                            </template>
                        </p>
                    </div>
                </template>
            </div>

            {{-- Footer Modal --}}
            <div class="border-t border-gray-100 p-4 bg-[#F8F6F2] flex items-center justify-end rounded-b-3xl">
                <button type="button" @click="closeModal()" class="rounded-xl bg-[#2F5D34] px-5 py-2 text-xs font-bold text-white hover:bg-[#235139] transition">
                    Tutup
                </button>
            </div>
        </div>
    </div>
</div>
@endsection
