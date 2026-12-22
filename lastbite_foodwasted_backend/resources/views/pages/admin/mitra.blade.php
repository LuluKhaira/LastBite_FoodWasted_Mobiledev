@extends('layout.admin')

@section('title', 'Data Mitra')

@section('content')
<div class="space-y-6" x-data="{
    showModal: false,
    selectedMitra: null,
    modalTab: 'produk',
    filterProduk: 'semua',
    showWarningModal: false,
    warningProduk: null,
    warningAlasan: 'gambar_kurang_bagus',
    openModal(mitra) {
        this.selectedMitra = mitra;
        this.modalTab = 'produk';
        this.filterProduk = 'semua';
        this.showModal = true;
        document.body.classList.add('overflow-hidden');
    },
    closeModal() {
        this.showModal = false;
        this.selectedMitra = null;
        document.body.classList.remove('overflow-hidden');
    },
    getProduks() {
        const list = (this.selectedMitra && this.selectedMitra.produks) ? this.selectedMitra.produks : [];
        return list
            .filter(p => this.filterProduk === 'semua' || (this.filterProduk === 'aktif' ? p.aktif : !p.aktif))
            .map((p, i) => ({ p: p, i: i }))
            .sort((a, b) => (Number(b.p.aktif) - Number(a.p.aktif)) || (a.i - b.i))
            .map(x => x.p);
    },
    hitungProduk(st) {
        const list = (this.selectedMitra && this.selectedMitra.produks) ? this.selectedMitra.produks : [];
        if (st === 'semua') return list.length;
        return list.filter(p => st === 'aktif' ? p.aktif : !p.aktif).length;
    },
    openWarning(produk) {
        this.warningProduk = produk;
        this.warningAlasan = 'gambar_kurang_bagus';
        this.showWarningModal = true;
    },
    closeWarning() {
        this.showWarningModal = false;
        this.warningProduk = null;
    }
}">
    @if(session('success'))
        <div class="rounded-2xl border border-green-200 bg-green-50 px-4 py-3 text-sm font-semibold text-green-800">
            {{ session('success') }}
        </div>
    @endif
    @if(session('error'))
        <div class="rounded-2xl border border-red-200 bg-red-50 px-4 py-3 text-sm font-semibold text-red-800">
            {{ session('error') }}
        </div>
    @endif
    <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
            <h1 class="text-2xl font-extrabold text-[#2F5D34]">Data Mitra</h1>
            <p class="text-sm text-[#4E7554] mt-1">Daftar seluruh mitra yang terdaftar di platform LastBite beserta produk surplusnya.</p>
        </div>
        <form action="" method="GET" class="relative w-full sm:w-64">
            <span class="material-symbols-outlined absolute left-3 top-1/2 -translate-y-1/2 text-[#4E7554]">search</span>
            <input type="text" name="q" value="{{ request('q') }}" placeholder="Cari nama usaha..."
                class="w-full rounded-full border-0 bg-white py-2 pl-10 pr-4 text-sm shadow-sm focus:ring-2 focus:ring-[#A7C957]">
        </form>
    </div>

    <div class="rounded-3xl bg-white shadow-sm overflow-hidden">
        <div class="overflow-x-auto">
            <table class="w-full min-w-[850px] text-left text-sm">
                <thead class="bg-[#A7C957]/20 text-xs font-bold uppercase tracking-wide text-[#4E7554]">
                    <tr>
                        <th class="px-6 py-4">Mitra</th>
                        <th class="px-4 py-4">Kontak</th>
                        <th class="px-4 py-4">Produk</th>
                        <th class="px-4 py-4">Saldo</th>
                        <th class="px-4 py-4 text-center">Status &amp; Peringatan</th>
                        <th class="px-4 py-4">Bergabung</th>
                        <th class="px-4 py-4 text-center">Aksi</th>
                    </tr>
                </thead>

                <tbody>
                    @forelse($mitras as $mitra)
                        @php
                            $status = strtolower(trim($mitra->status_verifikasi ?? ''));
                            $statusDisetujui = ['disetujui', 'approved'];
                            $statusMenunggu = ['pending', 'menunggu_verifikasi'];

                            $stLabel = in_array($status, $statusDisetujui) ? 'Disetujui' : ($status === 'ditolak' ? 'Ditolak' : 'Pending');
                            $stClass = in_array($status, $statusDisetujui) ? 'bg-green-100 text-green-700' : ($status === 'ditolak' ? 'bg-red-100 text-red-700' : 'bg-yellow-100 text-yellow-700');

                            $produksData = $mitra->produks->map(function ($p) {
                                return [
                                    'id' => $p->id,
                                    'nama' => $p->nama,
                                    'kategori' => $p->kategori,
                                    'deskripsi' => $p->deskripsi ?? '',
                                    'gambar' => $p->gambar ? asset('storage/' . $p->gambar) : null,
                                    'harga' => number_format($p->harga, 0, ',', '.'),
                                    'harga_asli' => $p->harga_asli ? number_format($p->harga_asli, 0, ',', '.') : null,
                                    'stok' => $p->stok,
                                    'satuan' => $p->satuan,
                                    'jam_tutup' => ($p->waktu_mulai && $p->waktu_selesai)
                                        ? substr($p->waktu_mulai, 0, 5) . ' - ' . substr($p->waktu_selesai, 0, 5) . ' WIB'
                                        : ($p->waktu_selesai ? 'Tutup ' . substr($p->waktu_selesai, 0, 5) . ' WIB' : 'Jam operasional fleksibel'),
                                    'kadaluarsa' => $p->kadaluarsa
                                        ? \Carbon\Carbon::parse($p->kadaluarsa)->timezone('Asia/Jakarta')->locale('id')->translatedFormat('d M Y, H:i') . ' WIB'
                                        : 'Tidak dicantumkan',
                                    'aktif' => (bool)$p->aktif,
                                ];
                            })->values();

                            $ktpExt = strtolower(pathinfo($mitra->foto_ktp ?? '', PATHINFO_EXTENSION));
                            $npwpExt = strtolower(pathinfo($mitra->foto_npwp ?? '', PATHINFO_EXTENSION));
                            $halalExt = strtolower(pathinfo($mitra->sertifikat_halal ?? '', PATHINFO_EXTENSION));
                            $peringatanMitra = (int) ($mitra->jumlah_peringatan ?? 0);
                            $batasMitra = (int) ($batasPeringatan ?? 3);
                            $isNonaktif = $mitra->dinonaktifkan_sampai && \Carbon\Carbon::parse($mitra->dinonaktifkan_sampai)->greaterThan(now());
                            $nonaktifSampaiTeks = $isNonaktif
                                ? \App\Services\ModerasiService::formatTanggalJam(\Carbon\Carbon::parse($mitra->dinonaktifkan_sampai))
                                : null;
                        @endphp

                        <tr class="border-t border-[#A7C957]/15 hover:bg-[#F8F6F2] transition">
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
                                        <p class="text-xs text-[#4E7554]">{{ $mitra->alamat ?? '-' }}</p>
                                    </div>
                                </div>
                            </td>

                            <td class="px-4 py-4 font-semibold">{{ $mitra->no_whatsapp ?? '-' }}</td>

                            <td class="px-4 py-4">
                                <span class="rounded-full bg-[#A7C957]/30 px-2.5 py-1 text-xs font-bold text-[#2F5D34]">
                                    {{ $mitra->produks->count() }} Produk
                                </span>
                            </td>

                            <td class="px-4 py-4 font-bold text-[#2F5D34]">
                                Rp {{ number_format($mitra->saldo ?? 0, 0, ',', '.') }}
                            </td>

                            <td class="px-4 py-4 text-center">
                                <div class="inline-flex flex-col items-center gap-1">
                                    @if($isNonaktif)
                                        <span class="rounded-full bg-red-100 px-2.5 py-0.5 text-xs font-bold text-red-700">Nonaktif</span>
                                        <span class="text-[11px] font-semibold text-red-600">Sampai {{ $nonaktifSampaiTeks }}</span>
                                    @else
                                        <span class="rounded-full bg-green-100 px-2.5 py-0.5 text-xs font-bold text-green-700">Aktif</span>
                                    @endif
                                    <span class="text-[11px] font-bold {{ $peringatanMitra > 0 ? 'text-amber-700' : 'text-[#4E7554]' }}">
                                        Peringatan: {{ $peringatanMitra }} / {{ $batasMitra }}
                                    </span>
                                </div>
                            </td>

                            <td class="px-4 py-4 text-xs text-[#4E7554]">
                                {{ ($mitra->updated_at ?? $mitra->created_at)?->timezone('Asia/Jakarta')->locale('id')->translatedFormat('d M Y') ?? '-' }}
                            </td>

                            <td class="px-4 py-4 text-center">
                                <button @click="openModal({
                                    id: {{ $mitra->id_mitra }},
                                    nama: '{{ addslashes($mitra->nama_usaha ?? 'Tanpa Nama') }}',
                                    alamat: '{{ addslashes($mitra->alamat ?? '-') }}',
                                    wa: '{{ $mitra->no_whatsapp ?? '-' }}',
                                    saldo: 'Rp {{ number_format($mitra->saldo ?? 0, 0, ',', '.') }}',
                                    statusLabel: '{{ $stLabel }}',
                                    statusClass: '{{ $stClass }}',
                                    ktp: '{{ $mitra->foto_ktp ? asset('storage/' . $mitra->foto_ktp) : null }}',
                                    ktp_url: '{{ $mitra->foto_ktp ? route('admin.mitra.dokumen', ['id' => $mitra->id_mitra, 'field' => 'foto_ktp']) : null }}',
                                    ktp_ext: '{{ $ktpExt }}',
                                    npwp: '{{ $mitra->foto_npwp ? asset('storage/' . $mitra->foto_npwp) : null }}',
                                    npwp_url: '{{ $mitra->foto_npwp ? route('admin.mitra.dokumen', ['id' => $mitra->id_mitra, 'field' => 'foto_npwp']) : null }}',
                                    npwp_ext: '{{ $npwpExt }}',
                                    halal: '{{ $mitra->sertifikat_halal ? asset('storage/' . $mitra->sertifikat_halal) : null }}',
                                    halal_url: '{{ $mitra->sertifikat_halal ? route('admin.mitra.dokumen', ['id' => $mitra->id_mitra, 'field' => 'sertifikat_halal']) : null }}',
                                    halal_ext: '{{ $halalExt }}',
                                    produks: @js($produksData)
                                })"
                                class="inline-flex items-center gap-1 rounded-lg bg-[#2F5D34] px-3 py-1.5 text-xs font-bold text-white hover:bg-[#235139] transition shadow-sm">
                                    <span class="material-symbols-outlined text-[16px]">visibility</span> Detail &amp; Produk
                                </button>
                            </td>
                        </tr>
                    @empty
                        <tr>
                            <td colspan="7" class="px-6 py-10 text-center text-[#4E7554]">
                                Belum ada data mitra aktif / disetujui.
                            </td>
                        </tr>
                    @endforelse
                </tbody>
            </table>
        </div>

        <div class="px-6 py-4 border-t border-[#A7C957]/15">
            {{ $mitras->links() }}
        </div>
    </div>

    {{-- ================= MODAL DETAIL MITRA & DAFTAR PRODUK ================= --}}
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
                        <span class="material-symbols-outlined text-2xl">storefront</span>
                    </div>
                    <div>
                        <div class="flex items-center gap-2">
                            <h3 class="text-xl font-extrabold text-[#2F5D34]" x-text="selectedMitra?.nama"></h3>
                            <span class="rounded-full bg-green-100 text-green-700 px-2.5 py-0.5 text-[11px] font-bold">Disetujui</span>
                        </div>
                        <p class="text-sm text-[#4E7554] mt-0.5" x-text="selectedMitra?.alamat"></p>
                    </div>
                </div>
                <button @click="closeModal()" class="text-gray-400 hover:text-gray-600 transition">
                    <span class="material-symbols-outlined">close</span>
                </button>
            </div>

            {{-- Tab Navigasi Modal --}}
            <div class="flex border-b border-gray-100 px-6 pt-3 bg-white gap-2">
                <button type="button" @click="modalTab = 'produk'"
                        :class="modalTab === 'produk' ? 'border-b-2 border-[#2F5D34] text-[#2F5D34] font-extrabold' : 'text-[#4E7554] font-semibold hover:text-[#2F5D34]'"
                        class="px-4 py-2 text-sm flex items-center gap-1.5 transition">
                    <span class="material-symbols-outlined text-[18px]">inventory_2</span>
                    Produk Dijual (<span x-text="selectedMitra?.produks?.length || 0"></span>)
                </button>
                <button type="button" @click="modalTab = 'dokumen'"
                        :class="modalTab === 'dokumen' ? 'border-b-2 border-[#2F5D34] text-[#2F5D34] font-extrabold' : 'text-[#4E7554] font-semibold hover:text-[#2F5D34]'"
                        class="px-4 py-2 text-sm flex items-center gap-1.5 transition">
                    <span class="material-symbols-outlined text-[18px]">description</span>
                    Berkas Legalitas &amp; Info Toko
                </button>
            </div>

            {{-- Body Modal --}}
            <div class="overflow-y-auto p-6 space-y-6">
                {{-- ================= TAB 1: DAFTAR PRODUK ================= --}}
                <div x-show="modalTab === 'produk'">
                    {{-- Navbar filter status produk --}}
                    <template x-if="selectedMitra?.produks && selectedMitra.produks.length > 0">
                        <div class="mb-4 flex flex-wrap items-center gap-2">
                            <span class="text-xs font-bold text-[#4E7554] mr-1">Status Produk:</span>

                            <button type="button" @click="filterProduk = 'semua'"
                                    :class="filterProduk === 'semua' ? 'bg-[#2F5D34] text-white shadow-sm' : 'bg-white text-gray-700 hover:bg-gray-100 border border-gray-200'"
                                    class="px-3 py-1 rounded-xl text-xs font-bold transition flex items-center gap-1.5">
                                <span>Semua</span>
                                <span class="px-1.5 rounded-full text-[10px]"
                                      :class="filterProduk === 'semua' ? 'bg-white/20 text-white' : 'bg-gray-100 text-gray-600'"
                                      x-text="hitungProduk('semua')"></span>
                            </button>

                            <button type="button" @click="filterProduk = 'aktif'"
                                    :class="filterProduk === 'aktif' ? 'bg-green-700 text-white shadow-sm' : 'bg-white text-green-800 hover:bg-green-50 border border-green-200'"
                                    class="px-3 py-1 rounded-xl text-xs font-bold transition flex items-center gap-1.5">
                                <span>Aktif</span>
                                <span class="px-1.5 rounded-full text-[10px]"
                                      :class="filterProduk === 'aktif' ? 'bg-white/20 text-white' : 'bg-green-100 text-green-800'"
                                      x-text="hitungProduk('aktif')"></span>
                            </button>

                            <button type="button" @click="filterProduk = 'nonaktif'"
                                    :class="filterProduk === 'nonaktif' ? 'bg-gray-600 text-white shadow-sm' : 'bg-white text-gray-700 hover:bg-gray-100 border border-gray-300'"
                                    class="px-3 py-1 rounded-xl text-xs font-bold transition flex items-center gap-1.5">
                                <span>Nonaktif</span>
                                <span class="px-1.5 rounded-full text-[10px]"
                                      :class="filterProduk === 'nonaktif' ? 'bg-white/20 text-white' : 'bg-gray-100 text-gray-600'"
                                      x-text="hitungProduk('nonaktif')"></span>
                            </button>
                        </div>
                    </template>

                    <template x-if="selectedMitra?.produks && selectedMitra.produks.length > 0">
                        <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
                            <template x-for="p in getProduks()" :key="p.id">
                                <div class="rounded-2xl border border-gray-200 bg-white p-4 shadow-sm hover:shadow-md transition flex flex-col justify-between">
                                    <div>
                                        <div class="flex items-start gap-3">
                                            <template x-if="p.gambar">
                                                <img :src="p.gambar" class="h-20 w-20 rounded-xl object-cover shrink-0 border border-gray-100" alt="Produk"
                                                     x-on:error="$event.target.style.display='none'">
                                            </template>
                                            <template x-if="!p.gambar">
                                                <div class="h-20 w-20 rounded-xl bg-[#A7C957]/20 flex items-center justify-center shrink-0 text-[#2F5D34]">
                                                    <span class="material-symbols-outlined text-3xl">fastfood</span>
                                                </div>
                                            </template>

                                            <div class="flex-1 min-w-0">
                                                <div class="flex items-center justify-between gap-1">
                                                    <span class="rounded bg-[#A7C957]/30 px-2 py-0.5 text-[10px] font-bold text-[#2F5D34]" x-text="p.kategori"></span>
                                                    <span class="text-[10px] font-bold px-2 py-0.5 rounded-full" :class="p.aktif ? 'bg-green-100 text-green-700' : 'bg-gray-100 text-gray-500'" x-text="p.aktif ? 'Aktif' : 'Nonaktif'"></span>
                                                </div>
                                                <h4 class="font-extrabold text-sm text-[#2F5D34] mt-1 truncate" x-text="p.nama"></h4>
                                                
                                                <div class="mt-1 flex items-baseline gap-1.5">
                                                    <span class="text-sm font-extrabold text-red-600">Rp <span x-text="p.harga"></span></span>
                                                    <template x-if="p.harga_asli">
                                                        <span class="text-xs text-gray-400 line-through">Rp <span x-text="p.harga_asli"></span></span>
                                                    </template>
                                                    <span class="text-[11px] text-[#4E7554]" x-text="'/' + (p.satuan || 'paket')"></span>
                                                </div>
                                            </div>
                                        </div>

                                        {{-- Detail Spesifikasi Produk: Stok, Jam Tutup, Expired --}}
                                        <div class="mt-3 grid grid-cols-2 gap-2 text-xs pt-3 border-t border-gray-100">
                                            <div class="flex items-center gap-1.5 text-gray-600">
                                                <span class="material-symbols-outlined text-sm text-[#4E7554]">inventory</span>
                                                <span>Stok: <strong class="text-gray-900" x-text="p.stok + ' ' + (p.satuan || 'paket')"></strong></span>
                                            </div>
                                            <div class="flex items-center gap-1.5 text-gray-600">
                                                <span class="material-symbols-outlined text-sm text-[#4E7554]">schedule</span>
                                                <span><strong class="text-gray-900" x-text="p.jam_tutup"></strong></span>
                                            </div>
                                        </div>

                                        <div class="mt-2 text-xs flex items-center gap-1.5 text-amber-800 bg-amber-50 p-2 rounded-xl">
                                            <span class="material-symbols-outlined text-sm text-amber-700">timer</span>
                                            <span>Kedaluwarsa (Exp): <strong x-text="p.kadaluarsa"></strong></span>
                                        </div>

                                        <div class="mt-3 pt-2 border-t border-gray-100 flex items-center justify-end">
                                            <button type="button" @click="openWarning(p)"
                                                class="inline-flex items-center gap-1 rounded-lg bg-amber-50 border border-amber-200 px-3 py-1.5 text-xs font-bold text-amber-800 hover:bg-amber-100 transition">
                                                <span class="material-symbols-outlined text-[15px]">warning</span>
                                                Beri Peringatan
                                            </button>
                                        </div>
                                    </div>
                                </div>
                            </template>
                        </div>
                    </template>

                    {{-- Kosong karena filter (ada produk, tapi tidak ada yang cocok) --}}
                    <template x-if="selectedMitra?.produks && selectedMitra.produks.length > 0 && getProduks().length === 0">
                        <div class="rounded-2xl bg-[#A7C957]/15 p-8 text-center text-sm text-[#4E7554]">
                            <span class="material-symbols-outlined text-4xl block mb-2 text-[#2F5D34]">inventory_2</span>
                            <p class="font-extrabold text-[#2F5D34]" x-text="filterProduk === 'aktif' ? 'Tidak Ada Produk Aktif' : 'Tidak Ada Produk Nonaktif'"></p>
                            <p class="text-xs mt-1">Coba pilih status produk yang lain.</p>
                        </div>
                    </template>

                    <template x-if="!selectedMitra?.produks || selectedMitra.produks.length === 0">
                        <div class="rounded-2xl bg-[#A7C957]/15 p-8 text-center text-sm text-[#4E7554]">
                            <span class="material-symbols-outlined text-4xl block mb-2 text-[#2F5D34]">production_quantity_limits</span>
                            <p class="font-extrabold text-[#2F5D34]">Belum Ada Produk Surplus</p>
                            <p class="text-xs mt-1">Mitra ini belum mengunggah produk surplus makanan ke sistem.</p>
                        </div>
                    </template>
                </div>

                {{-- ================= TAB 2: BERKAS LEGALITAS ================= --}}
                <div x-show="modalTab === 'dokumen'" class="space-y-6">
                    {{-- Grid Informasi --}}
                    <div class="grid grid-cols-1 md:grid-cols-2 gap-4 rounded-xl border border-gray-100 p-4 text-sm bg-gray-50/50">
                        <div>
                            <p class="text-xs font-bold text-[#4E7554] mb-1">Kontak WhatsApp</p>
                            <p class="font-semibold">
                                <a :href="'https://wa.me/' + (selectedMitra?.wa ? selectedMitra.wa.replace(/^0/, '62') : '')" target="_blank" class="text-blue-600 hover:underline flex items-center gap-1">
                                    <span x-text="selectedMitra?.wa"></span>
                                    <span class="material-symbols-outlined text-xs">open_in_new</span>
                                </a>
                            </p>
                        </div>
                        <div>
                            <p class="text-xs font-bold text-[#4E7554] mb-1">Saldo Toko</p>
                            <p class="font-extrabold text-[#2F5D34]" x-text="selectedMitra?.saldo"></p>
                        </div>
                        <div class="col-span-2">
                            <p class="text-xs font-bold text-[#4E7554] mb-1">Alamat Fisik Outlet</p>
                            <p class="font-semibold text-gray-800" x-text="selectedMitra?.alamat"></p>
                        </div>
                    </div>

                    {{-- Foto Dokumen --}}
                    <div>
                        <h4 class="text-sm font-extrabold text-[#2F5D34] mb-3">Dokumen Legalitas &amp; Identitas</h4>
                        <div class="grid grid-cols-1 sm:grid-cols-3 gap-3">
                            {{-- KTP --}}
                            <div class="rounded-xl border border-gray-200 overflow-hidden bg-white shadow-sm flex flex-col justify-between">
                                <template x-if="selectedMitra?.ktp">
                                    <a :href="selectedMitra.ktp_url || selectedMitra.ktp" target="_blank" class="block">
                                        <img :src="selectedMitra.ktp" class="w-full h-32 object-cover hover:opacity-90" alt="KTP"
                                             x-on:error="$event.target.style.display='none'">
                                    </a>
                                </template>
                                <template x-if="!selectedMitra?.ktp">
                                    <div class="w-full h-32 bg-gray-50 flex items-center justify-center text-xs text-gray-400">Tidak ada KTP</div>
                                </template>
                                <div class="p-2 bg-white border-t border-gray-100 flex items-center justify-between px-3">
                                    <p class="text-[11px] font-bold text-[#2F5D34]">KTP Pemilik Usaha</p>
                                    <template x-if="selectedMitra?.ktp_url">
                                        <a :href="selectedMitra.ktp_url" target="_blank" class="text-[11px] font-extrabold text-blue-600 hover:underline">Buka</a>
                                    </template>
                                </div>
                            </div>

                            {{-- NPWP --}}
                            <div class="rounded-xl border border-gray-200 overflow-hidden bg-white shadow-sm flex flex-col justify-between">
                                <template x-if="selectedMitra?.npwp">
                                    <a :href="selectedMitra.npwp_url || selectedMitra.npwp" target="_blank" class="block">
                                        <img :src="selectedMitra.npwp" class="w-full h-32 object-cover hover:opacity-90" alt="NPWP"
                                             x-on:error="$event.target.style.display='none'">
                                    </a>
                                </template>
                                <template x-if="!selectedMitra?.npwp">
                                    <div class="w-full h-32 bg-gray-50 flex items-center justify-center text-xs text-gray-400">Tidak ada NPWP</div>
                                </template>
                                <div class="p-2 bg-white border-t border-gray-100 flex items-center justify-between px-3">
                                    <p class="text-[11px] font-bold text-[#2F5D34]">NPWP / Legalitas</p>
                                    <template x-if="selectedMitra?.npwp_url">
                                        <a :href="selectedMitra.npwp_url" target="_blank" class="text-[11px] font-extrabold text-blue-600 hover:underline">Buka</a>
                                    </template>
                                </div>
                            </div>

                            {{-- Halal --}}
                            <div class="rounded-xl border border-gray-200 overflow-hidden bg-white shadow-sm flex flex-col justify-between">
                                <template x-if="selectedMitra?.halal">
                                    <div>
                                        <template x-if="selectedMitra.halal_ext === 'pdf'">
                                            <div class="w-full h-32 bg-red-50 flex flex-col items-center justify-center p-3 text-center">
                                                <span class="material-symbols-outlined text-red-600 text-3xl mb-1">picture_as_pdf</span>
                                                <span class="text-xs font-bold text-red-700">Dokumen PDF</span>
                                            </div>
                                        </template>
                                        <template x-if="selectedMitra.halal_ext === 'heic' || selectedMitra.halal_ext === 'heif'">
                                            <div class="w-full h-32 bg-amber-50 flex flex-col items-center justify-center p-3 text-center">
                                                <span class="material-symbols-outlined text-amber-600 text-3xl mb-1">photo</span>
                                                <span class="text-xs font-bold text-amber-800">Format Gambar HEIC</span>
                                            </div>
                                        </template>
                                        <template x-if="selectedMitra.halal_ext !== 'pdf' && selectedMitra.halal_ext !== 'heic' && selectedMitra.halal_ext !== 'heif'">
                                            <a :href="selectedMitra.halal_url || selectedMitra.halal" target="_blank">
                                                <img :src="selectedMitra.halal" class="w-full h-32 object-cover hover:opacity-90" alt="Halal"
                                                     x-on:error="$event.target.style.display='none'">
                                            </a>
                                        </template>
                                    </div>
                                </template>
                                <template x-if="!selectedMitra?.halal">
                                    <div class="w-full h-32 bg-gray-50 flex items-center justify-center text-xs text-gray-400">Tidak ada sertifikat</div>
                                </template>
                                <div class="p-2 bg-white border-t border-gray-100 flex items-center justify-between px-3">
                                    <p class="text-[11px] font-bold text-[#2F5D34]">Sertifikat Halal</p>
                                    <template x-if="selectedMitra?.halal_url">
                                        <a :href="selectedMitra.halal_url" target="_blank" class="text-[11px] font-extrabold text-blue-600 hover:underline">Buka</a>
                                    </template>
                                </div>
                            </div>
                        </div>
                    </div>
                </div>
            </div>

            {{-- Footer Modal --}}
            <div class="border-t border-gray-100 p-4 bg-[#F8F6F2] flex items-center justify-end rounded-b-3xl">
                <button type="button" @click="closeModal()" class="rounded-xl bg-[#2F5D34] px-5 py-2 text-xs font-bold text-white hover:bg-[#235139] transition">
                    Tutup
                </button>
            </div>
        </div>
    </div>

    {{-- ================= MODAL BERI PERINGATAN PRODUK ================= --}}
    <div x-cloak x-show="showWarningModal" class="fixed inset-0 z-[60] flex items-center justify-center p-4" role="dialog" aria-modal="true">
        <div @click="closeWarning()" class="absolute inset-0 bg-black/50 backdrop-blur-sm"></div>
        <div class="relative w-full max-w-md rounded-3xl bg-white p-6 shadow-2xl">
            <div class="flex items-start justify-between gap-3">
                <div>
                    <h4 class="text-lg font-extrabold text-[#2F5D34]">Beri Peringatan Produk</h4>
                    <p class="text-xs text-[#4E7554] mt-0.5">Produk: <strong x-text="warningProduk?.nama"></strong></p>
                </div>
                <button type="button" @click="closeWarning()" class="text-gray-400 hover:text-gray-600">
                    <span class="material-symbols-outlined">close</span>
                </button>
            </div>

            <form method="POST" :action="'/admin/produk/' + (warningProduk?.id || 0) + '/peringatan'" class="mt-4 space-y-3">
                @csrf
                <label class="flex items-start gap-3 rounded-2xl border p-3 cursor-pointer transition"
                    :class="warningAlasan === 'gambar_kurang_bagus' ? 'border-[#2F5D34] bg-[#A7C957]/15' : 'border-gray-200'">
                    <input type="radio" name="alasan" value="gambar_kurang_bagus" x-model="warningAlasan" class="mt-1">
                    <div>
                        <p class="text-sm font-bold text-[#2F5D34]">Gambar kurang bagus</p>
                        <p class="text-xs text-[#4E7554]">Kirim notifikasi perbaikan foto. Tidak menambah hitungan pelanggaran.</p>
                    </div>
                </label>

                <label class="flex items-start gap-3 rounded-2xl border p-3 cursor-pointer transition"
                    :class="warningAlasan === 'gambar_tidak_pantas' ? 'border-red-500 bg-red-50' : 'border-gray-200'">
                    <input type="radio" name="alasan" value="gambar_tidak_pantas" x-model="warningAlasan" class="mt-1">
                    <div>
                        <p class="text-sm font-bold text-red-700">Gambar tidak pantas / tidak senonoh</p>
                        <p class="text-xs text-red-600">Kirim peringatan keras dan tambah hitungan pelanggaran mitra (+1).</p>
                    </div>
                </label>

                <div class="flex items-center justify-end gap-2 pt-2">
                    <button type="button" @click="closeWarning()" class="rounded-xl border border-gray-200 px-4 py-2 text-xs font-bold text-gray-600 hover:bg-gray-50">
                        Batal
                    </button>
                    <button type="submit" class="rounded-xl bg-[#2F5D34] px-4 py-2 text-xs font-bold text-white hover:bg-[#235139]">
                        Kirim Peringatan
                    </button>
                </div>
            </form>
        </div>
    </div>
</div>
@endsection