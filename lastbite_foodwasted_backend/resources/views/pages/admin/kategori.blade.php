@extends('layout.admin')

@section('title', 'Kategori Produk')

@section('content')
@php
    $petaIkonMaterial = [
        'Roti & Pastry' => 'bakery_dining',
        'Roti Tawar'    => 'breakfast_dining',
        'Siap Santap'   => 'lunch_dining',
        'Sayur & Buah'  => 'nutrition',
        'Olahan Dapur'  => 'skillet',
    ];

    $totalSemua     = $kategoris->count();
    $aktifDimakan   = (int) ($kuotaAktif['dimakan'] ?? 0);
    $aktifOlahan    = (int) ($kuotaAktif['olahan_dapur'] ?? 0);

    $kategoriPayload = $kategoris->map(function ($k) use ($petaIkonMaterial, $jumlahProduk) {
        return [
            'id'                  => $k->id,
            'nama'                => $k->nama,
            'tipe'                => $k->tipe,
            'icon'                => $k->icon ?? '',
            'material_icon'       => $petaIkonMaterial[$k->nama] ?? null,
            'tujuan_id'           => $k->tujuan_id,
            'harga_per_kg'        => (int) ($k->harga_per_kg ?? 0),
            'urutan'              => (int) ($k->urutan ?? 0),
            'aktif'               => (bool) $k->aktif,
            'peringatan_sensitif' => (bool) $k->peringatan_sensitif,
            'pesan_peringatan'    => $k->pesan_peringatan ?? '',
            'jumlah_produk'       => (int) ($jumlahProduk[$k->id] ?? 0),
        ];
    })->values();
@endphp

<div class="space-y-6"
     x-data="{
        tab: 'semua',
        tambahTerbuka: false,
        editTerbuka: false,
        hapusTerbuka: false,

        formTambah: {
            nama: '',
            tipe: 'dimakan',
            icon: '🍽️',
            peringatan_sensitif: false,
            pesan_peringatan: '',
            urutan: {{ ($kategoris->max('urutan') ?? 0) + 1 }}
        },

        formEdit: {
            id: null,
            nama: '',
            tipe: 'dimakan',
            icon: '🍽️',
            tujuan_id: '',
            harga_per_kg: 0,
            urutan: 1,
            peringatan_sensitif: false,
            pesan_peringatan: ''
        },

        itemHapus: {
            id: null,
            nama: '',
            jumlah_produk: 0
        },

        daftarIkonCepat: ['🥐', '🍞', '🍱', '🥬', '🥗', '🍛', '🧁', '🥤', '🍲', '🍽️'],

        openTambah() {
            this.formTambah = {
                nama: '',
                tipe: this.tab === 'olahan_dapur' ? 'olahan_dapur' : 'dimakan',
                icon: this.tab === 'olahan_dapur' ? '🍲' : '🍽️',
                peringatan_sensitif: this.tab === 'olahan_dapur',
                pesan_peringatan: '',
                urutan: {{ ($kategoris->max('urutan') ?? 0) + 1 }}
            };
            this.tambahTerbuka = true;
            document.body.classList.add('overflow-hidden');
        },

        openEdit(kat) {
            this.formEdit = {
                id: kat.id,
                nama: kat.nama,
                tipe: kat.tipe,
                icon: kat.icon || '🍽️',
                tujuan_id: kat.tujuan_id ?? '',
                harga_per_kg: kat.harga_per_kg ?? 0,
                urutan: kat.urutan ?? 1,
                peringatan_sensitif: Boolean(kat.peringatan_sensitif),
                pesan_peringatan: kat.pesan_peringatan || ''
            };
            this.editTerbuka = true;
            document.body.classList.add('overflow-hidden');
        },

        openHapus(kat) {
            this.itemHapus = {
                id: kat.id,
                nama: kat.nama,
                jumlah_produk: kat.jumlah_produk || 0
            };
            this.hapusTerbuka = true;
            document.body.classList.add('overflow-hidden');
        },

        tutupModal() {
            this.tambahTerbuka = false;
            this.editTerbuka = false;
            this.hapusTerbuka = false;
            document.body.classList.remove('overflow-hidden');
        }
     }"
     @keydown.escape.window="tutupModal()">

    {{-- Header --}}
    <div class="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
        <div>
            <h1 class="font-heading text-2xl sm:text-[26px] font-bold tracking-tight text-[#0F2419]">Kategori Produk</h1>
            <p class="mt-1 text-sm text-[#5F6F65]">
                Kelola kategori produk beserta pengaturan peringatan sensitif yang tampil di aplikasi.
            </p>
        </div>
        <button type="button" @click="openTambah()"
                class="inline-flex items-center justify-center gap-2 rounded-xl bg-[#0B3B24] px-4 py-2.5 text-sm font-semibold text-white shadow-xs hover:bg-[#082B1A] transition cursor-pointer shrink-0">
            <span class="material-symbols-outlined text-[18px]">add</span>
            Tambah Kategori
        </button>
    </div>

    {{-- Alert Feedback --}}
    @if(session('success'))
        <div class="flex items-center gap-2.5 rounded-xl border border-emerald-200 bg-emerald-50 px-4 py-3 text-sm font-medium text-emerald-800">
            <span class="material-symbols-outlined text-[20px] text-emerald-600">check_circle</span>
            <span>{{ session('success') }}</span>
        </div>
    @endif
    @if(session('error'))
        <div class="flex items-center gap-2.5 rounded-xl border border-red-200 bg-red-50 px-4 py-3 text-sm font-medium text-red-800">
            <span class="material-symbols-outlined text-[20px] text-red-600">error</span>
            <span>{{ session('error') }}</span>
        </div>
    @endif
    @if($errors->any())
        <div class="flex items-center gap-2.5 rounded-xl border border-red-200 bg-red-50 px-4 py-3 text-sm font-medium text-red-800">
            <span class="material-symbols-outlined text-[20px] text-red-600">warning</span>
            <span>{{ $errors->first() }}</span>
        </div>
    @endif

    {{-- Tabs Filter Kelompok --}}
    <div class="flex items-center gap-6 overflow-x-auto border-b border-[#E5E7EB]">
        <button type="button" @click="tab = 'semua'"
                :class="tab === 'semua'
                    ? 'border-[#0B3B24] text-[#0F2419] font-semibold'
                    : 'border-transparent text-[#6B7280] hover:text-[#111827] font-medium'"
                class="inline-flex items-center gap-2 whitespace-nowrap border-b-2 pb-3 -mb-px text-sm transition cursor-pointer">
            <span>Semua</span>
            <span :class="tab === 'semua' ? 'bg-[#E9EFEA] text-[#0B3B24]' : 'bg-[#F3F4F6] text-[#6B7280]'"
                  class="rounded-full px-2 py-0.5 text-xs font-semibold">
                {{ $totalSemua }}
            </span>
        </button>

        <button type="button" @click="tab = 'dimakan'"
                :class="tab === 'dimakan'
                    ? 'border-[#0B3B24] text-[#0F2419] font-semibold'
                    : 'border-transparent text-[#6B7280] hover:text-[#111827] font-medium'"
                class="inline-flex items-center gap-2 whitespace-nowrap border-b-2 pb-3 -mb-px text-sm transition cursor-pointer">
            <span>Konsumsi Manusia</span>
            <span :class="tab === 'dimakan' ? 'bg-[#E9EFEA] text-[#0B3B24]' : 'bg-[#F3F4F6] text-[#6B7280]'"
                  class="rounded-full px-2 py-0.5 text-xs font-semibold">
                {{ $aktifDimakan }}/{{ $batasAktif }}
            </span>
        </button>

        <button type="button" @click="tab = 'olahan_dapur'"
                :class="tab === 'olahan_dapur'
                    ? 'border-[#0B3B24] text-[#0F2419] font-semibold'
                    : 'border-transparent text-[#6B7280] hover:text-[#111827] font-medium'"
                class="inline-flex items-center gap-2 whitespace-nowrap border-b-2 pb-3 -mb-px text-sm transition cursor-pointer">
            <span>Olahan Dapur</span>
            <span :class="tab === 'olahan_dapur' ? 'bg-[#FEF3C7] text-[#92400E]' : 'bg-[#F3F4F6] text-[#6B7280]'"
                  class="rounded-full px-2 py-0.5 text-xs font-semibold">
                {{ $aktifOlahan }}/{{ $batasAktif }}
            </span>
        </button>
    </div>

    {{-- Desktop Table Card --}}
    <div class="hidden md:block rounded-2xl border border-[#E5E7EB] bg-white shadow-xs">
        <table class="w-full text-left border-collapse">
            <thead>
                <tr class="border-b border-[#E5E7EB] bg-[#F8FAF8] text-xs font-semibold text-[#6B7280]">
                    <th class="px-6 py-3.5 rounded-tl-2xl">Nama Kategori</th>
                    <th class="px-4 py-3.5">Kelompok</th>
                    <th class="px-4 py-3.5">Produk</th>
                    <th class="px-4 py-3.5">Peringatan Sensitif</th>
                    <th class="px-4 py-3.5">Status</th>
                    <th class="px-6 py-3.5 text-right rounded-tr-2xl">Aksi</th>
                </tr>
            </thead>
            <tbody class="divide-y divide-[#F1F3F2] text-sm">
                @forelse($kategoris as $kat)
                    @php
                        $isOlahan = $kat->tipe === 'olahan_dapur';
                        $matIcon  = $petaIkonMaterial[$kat->nama] ?? null;
                        $jmlProd  = (int) ($jumlahProduk[$kat->id] ?? 0);
                        $rowJson  = $kategoriPayload->firstWhere('id', $kat->id);
                        $dropUp   = $loop->remaining < 2;
                    @endphp
                    <tr x-show="tab === 'semua' || tab === '{{ $kat->tipe }}'"
                        class="hover:bg-[#FAFAFA] transition-colors">
                        {{-- Nama Kategori --}}
                        <td class="px-6 py-3.5">
                            <div class="flex items-center gap-3.5">
                                <div class="grid h-10 w-10 shrink-0 place-items-center rounded-xl {{ $isOlahan ? 'bg-[#FEF3C7] text-[#92400E]' : 'bg-[#F3F4F2] text-[#374151]' }}">
                                    @if($matIcon)
                                        <span class="material-symbols-outlined text-[20px]">{{ $matIcon }}</span>
                                    @elseif(preg_match('/^[a-z0-9_]+$/', (string) $kat->icon))
                                        <span class="material-symbols-outlined text-[20px]">{{ $kat->icon }}</span>
                                    @elseif(!empty($kat->icon))
                                        <span class="text-lg leading-none">{{ $kat->icon }}</span>
                                    @else
                                        <span class="material-symbols-outlined text-[20px]">category</span>
                                    @endif
                                </div>
                                <div class="min-w-0">
                                    <p class="font-semibold text-[#111827] leading-snug">{{ $kat->nama }}</p>
                                    @if(!empty($kat->pesan_peringatan))
                                        <p class="text-xs text-[#6B7280] truncate max-w-[240px] mt-0.5" title="{{ $kat->pesan_peringatan }}">
                                            {{ $kat->pesan_peringatan }}
                                        </p>
                                    @endif
                                </div>
                            </div>
                        </td>

                        {{-- Kelompok --}}
                        <td class="px-4 py-3.5 whitespace-nowrap">
                            @if($isOlahan)
                                <span class="inline-flex items-center rounded-full bg-[#FEF3C7] px-3 py-1 text-xs font-medium text-[#92400E]">
                                    Olahan Dapur
                                </span>
                            @else
                                <span class="inline-flex items-center rounded-full bg-[#F1F3EF] px-3 py-1 text-xs font-medium text-[#4B5548]">
                                    Konsumsi Manusia
                                </span>
                            @endif
                        </td>

                        {{-- Produk --}}
                        <td class="px-4 py-3.5 whitespace-nowrap text-[#4B5563]">
                            {{ $jmlProd }} produk
                        </td>

                        {{-- Peringatan Sensitif (Toggle Switch) --}}
                        <td class="px-4 py-3.5">
                            <form action="{{ route('admin.kategori.toggleSensitif', $kat->id) }}" method="POST" class="inline-flex items-center">
                                @csrf
                                <button type="submit"
                                        role="switch"
                                        aria-checked="{{ $kat->peringatan_sensitif ? 'true' : 'false' }}"
                                        title="{{ $kat->peringatan_sensitif ? 'Nonaktifkan peringatan sensitif' : 'Aktifkan peringatan sensitif' }}"
                                        class="relative inline-flex h-6 w-11 shrink-0 cursor-pointer items-center rounded-full p-0.5 transition-colors duration-200 focus:outline-none focus:ring-2 focus:ring-[#0B3B24]/30 {{ $kat->peringatan_sensitif ? 'bg-[#0B3B24]' : 'bg-[#E5E7EB]' }}">
                                    <span class="pointer-events-none inline-block h-5 w-5 transform rounded-full bg-white shadow-xs transition duration-200 {{ $kat->peringatan_sensitif ? 'translate-x-5' : 'translate-x-0' }}"></span>
                                </button>
                            </form>
                        </td>

                        {{-- Status --}}
                        <td class="px-4 py-3.5 whitespace-nowrap">
                            @if($kat->aktif)
                                <span class="inline-flex items-center gap-1.5 rounded-full bg-[#DCFCE7] px-3 py-1 text-xs font-semibold text-[#15803D]">
                                    <span class="h-1.5 w-1.5 rounded-full bg-[#16A34A]"></span>
                                    Aktif
                                </span>
                            @else
                                <span class="inline-flex items-center gap-1.5 rounded-full bg-[#F3F4F6] px-3 py-1 text-xs font-semibold text-[#6B7280]">
                                    <span class="h-1.5 w-1.5 rounded-full bg-[#9CA3AF]"></span>
                                    Nonaktif
                                </span>
                            @endif
                        </td>

                        {{-- Aksi --}}
                        <td class="px-6 py-3.5 text-right whitespace-nowrap">
                            <div class="inline-flex items-center justify-end gap-1" x-data="{ openMenu: false }">
                                <button type="button"
                                        @click="openEdit(@js($rowJson))"
                                        title="Ubah kategori"
                                        class="grid h-8 w-8 place-items-center rounded-lg text-[#4B5563] hover:bg-gray-100 hover:text-[#0B3B24] transition cursor-pointer">
                                    <span class="material-symbols-outlined text-[18px]">edit</span>
                                </button>

                                <div class="relative">
                                    <button type="button"
                                            @click="openMenu = !openMenu"
                                            title="Opsi lainnya"
                                            class="grid h-8 w-8 place-items-center rounded-lg text-[#4B5563] hover:bg-gray-100 hover:text-[#111827] transition cursor-pointer">
                                        <span class="material-symbols-outlined text-[18px]">more_vert</span>
                                    </button>

                                    <div x-cloak x-show="openMenu" @click.outside="openMenu = false" x-transition
                                         class="absolute right-0 {{ $dropUp ? 'bottom-full mb-1.5' : 'top-full mt-1.5' }} z-30 w-44 rounded-xl border border-gray-200 bg-white py-1.5 text-left shadow-lg">
                                        <form action="{{ route('admin.kategori.toggle', $kat->id) }}" method="POST">
                                            @csrf
                                            <button type="submit"
                                                    class="flex w-full items-center gap-2.5 px-3.5 py-2 text-xs font-semibold text-[#374151] hover:bg-[#F8FAF8] transition cursor-pointer">
                                                <span class="material-symbols-outlined text-[17px]">{{ $kat->aktif ? 'pause_circle' : 'check_circle' }}</span>
                                                <span>{{ $kat->aktif ? 'Nonaktifkan' : 'Aktifkan' }}</span>
                                            </button>
                                        </form>
                                        <button type="button"
                                                @click="openMenu = false; openHapus(@js($rowJson))"
                                                class="flex w-full items-center gap-2.5 px-3.5 py-2 text-xs font-semibold text-red-600 hover:bg-red-50 transition cursor-pointer">
                                            <span class="material-symbols-outlined text-[17px]">delete</span>
                                            <span>Hapus Kategori</span>
                                        </button>
                                    </div>
                                </div>
                            </div>
                        </td>
                    </tr>
                @empty
                    <tr>
                        <td colspan="6" class="px-6 py-12 text-center text-sm text-[#6B7280]">
                            Belum ada kategori produk. Klik tombol <b>+ Tambah Kategori</b> untuk menambahkan.
                        </td>
                    </tr>
                @endforelse
            </tbody>
        </table>
    </div>

    {{-- Mobile Cards View --}}
    <div class="space-y-3 md:hidden">
        @forelse($kategoris as $kat)
            @php
                $isOlahan = $kat->tipe === 'olahan_dapur';
                $matIcon  = $petaIkonMaterial[$kat->nama] ?? null;
                $jmlProd  = (int) ($jumlahProduk[$kat->id] ?? 0);
                $rowJson  = $kategoriPayload->firstWhere('id', $kat->id);
            @endphp
            <div x-show="tab === 'semua' || tab === '{{ $kat->tipe }}'"
                 class="rounded-2xl border border-[#E5E7EB] bg-white p-4 shadow-xs space-y-3">
                <div class="flex items-start justify-between gap-3">
                    <div class="flex items-center gap-3 min-w-0">
                        <div class="grid h-10 w-10 shrink-0 place-items-center rounded-xl {{ $isOlahan ? 'bg-[#FEF3C7] text-[#92400E]' : 'bg-[#F3F4F2] text-[#374151]' }}">
                            @if($matIcon)
                                <span class="material-symbols-outlined text-[20px]">{{ $matIcon }}</span>
                            @elseif(!empty($kat->icon))
                                <span class="text-lg leading-none">{{ $kat->icon }}</span>
                            @else
                                <span class="material-symbols-outlined text-[20px]">category</span>
                            @endif
                        </div>
                        <div class="min-w-0">
                            <p class="font-semibold text-[#111827] truncate">{{ $kat->nama }}</p>
                            <div class="mt-1 flex flex-wrap items-center gap-2">
                                <span class="inline-flex items-center rounded-full px-2.5 py-0.5 text-[11px] font-medium {{ $isOlahan ? 'bg-[#FEF3C7] text-[#92400E]' : 'bg-[#F1F3EF] text-[#4B5548]' }}">
                                    {{ $isOlahan ? 'Olahan Dapur' : 'Konsumsi Manusia' }}
                                </span>
                                <span class="text-xs text-[#6B7280]">{{ $jmlProd }} produk</span>
                            </div>
                        </div>
                    </div>
                    @if($kat->aktif)
                        <span class="inline-flex items-center gap-1 rounded-full bg-[#DCFCE7] px-2.5 py-0.5 text-[11px] font-semibold text-[#15803D] shrink-0">
                            <span class="h-1.5 w-1.5 rounded-full bg-[#16A34A]"></span> Aktif
                        </span>
                    @else
                        <span class="inline-flex items-center gap-1 rounded-full bg-[#F3F4F6] px-2.5 py-0.5 text-[11px] font-semibold text-[#6B7280] shrink-0">
                            <span class="h-1.5 w-1.5 rounded-full bg-[#9CA3AF]"></span> Nonaktif
                        </span>
                    @endif
                </div>

                <div class="flex items-center justify-between border-t border-[#F1F3F2] pt-3">
                    <form action="{{ route('admin.kategori.toggleSensitif', $kat->id) }}" method="POST" class="flex items-center gap-2">
                        @csrf
                        <span class="text-xs font-medium text-[#4B5563]">Peringatan Sensitif</span>
                        <button type="submit"
                                class="relative inline-flex h-5 w-10 items-center rounded-full p-0.5 transition-colors {{ $kat->peringatan_sensitif ? 'bg-[#0B3B24]' : 'bg-[#E5E7EB]' }}">
                            <span class="inline-block h-4 w-4 transform rounded-full bg-white shadow-xs transition {{ $kat->peringatan_sensitif ? 'translate-x-5' : 'translate-x-0' }}"></span>
                        </button>
                    </form>

                    <div class="flex items-center gap-1">
                        <button type="button" @click="openEdit(@js($rowJson))"
                                class="rounded-lg p-1.5 text-[#4B5563] hover:bg-gray-100">
                            <span class="material-symbols-outlined text-[18px]">edit</span>
                        </button>
                        <form action="{{ route('admin.kategori.toggle', $kat->id) }}" method="POST">
                            @csrf
                            <button type="submit" class="rounded-lg p-1.5 text-[#4B5563] hover:bg-gray-100" title="{{ $kat->aktif ? 'Nonaktifkan' : 'Aktifkan' }}">
                                <span class="material-symbols-outlined text-[18px]">{{ $kat->aktif ? 'pause_circle' : 'check_circle' }}</span>
                            </button>
                        </form>
                        <button type="button" @click="openHapus(@js($rowJson))"
                                class="rounded-lg p-1.5 text-red-600 hover:bg-red-50">
                            <span class="material-symbols-outlined text-[18px]">delete</span>
                        </button>
                    </div>
                </div>
            </div>
        @empty
            <div class="rounded-2xl border border-[#E5E7EB] bg-white p-8 text-center text-sm text-[#6B7280]">
                Belum ada kategori produk.
            </div>
        @endforelse
    </div>

    {{-- ================= MODAL TAMBAH KATEGORI ================= --}}
    <div x-cloak x-show="tambahTerbuka" x-transition.opacity
         class="fixed inset-0 z-50 flex items-center justify-center p-4" role="dialog" aria-modal="true">
        <div @click="tutupModal()" class="absolute inset-0 bg-black/40 backdrop-blur-xs"></div>

        <div class="relative w-full max-w-lg rounded-2xl bg-white shadow-2xl border border-gray-100 overflow-hidden">
            <div class="flex items-center justify-between border-b border-gray-100 px-6 py-4">
                <div>
                    <h2 class="font-heading text-lg font-bold text-[#0F2419]">Tambah Kategori</h2>
                    <p class="text-xs text-[#6B7280]">Kategori aktif akan langsung tampil di aplikasi.</p>
                </div>
                <button type="button" @click="tutupModal()" class="grid h-8 w-8 place-items-center rounded-lg text-gray-400 hover:bg-gray-100 hover:text-gray-700 cursor-pointer">
                    <span class="material-symbols-outlined text-[20px]">close</span>
                </button>
            </div>

            <form action="{{ route('admin.kategori.simpan') }}" method="POST" class="p-6 space-y-4">
                @csrf
                <div>
                    <label class="block text-xs font-semibold text-[#374151] mb-1.5">Kelompok Kategori</label>
                    <select name="tipe" x-model="formTambah.tipe" required
                            class="w-full rounded-xl border border-gray-200 bg-[#FAFAFA] px-3.5 py-2.5 text-sm font-medium text-[#111827] focus:border-[#0B3B24] focus:outline-none focus:ring-2 focus:ring-[#0B3B24]/15">
                        <option value="dimakan">Konsumsi Manusia ({{ $aktifDimakan }}/{{ $batasAktif }} aktif)</option>
                        <option value="olahan_dapur">Olahan Dapur ({{ $aktifOlahan }}/{{ $batasAktif }} aktif)</option>
                    </select>
                </div>

                <div class="grid grid-cols-1 sm:grid-cols-4 gap-3">
                    <div class="sm:col-span-3">
                        <label class="block text-xs font-semibold text-[#374151] mb-1.5">Nama Kategori</label>
                        <input type="text" name="nama" x-model="formTambah.nama" required maxlength="60"
                               placeholder="Contoh: Minuman & Dessert"
                               class="w-full rounded-xl border border-gray-200 bg-[#FAFAFA] px-3.5 py-2.5 text-sm text-[#111827] focus:border-[#0B3B24] focus:outline-none focus:ring-2 focus:ring-[#0B3B24]/15">
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-[#374151] mb-1.5">Ikon</label>
                        <input type="text" name="icon" x-model="formTambah.icon" maxlength="12"
                               class="w-full rounded-xl border border-gray-200 bg-[#FAFAFA] px-3 py-2.5 text-center text-base focus:border-[#0B3B24] focus:outline-none">
                    </div>
                </div>

                <div>
                    <p class="text-[11px] font-medium text-[#6B7280] mb-1.5">Pilih cepat ikon:</p>
                    <div class="flex flex-wrap gap-1.5">
                        <template x-for="ico in daftarIkonCepat" :key="ico">
                            <button type="button" @click="formTambah.icon = ico"
                                    :class="formTambah.icon === ico ? 'border-[#0B3B24] bg-[#E9EFEA]' : 'border-gray-200 bg-white hover:bg-gray-50'"
                                    class="grid h-8 w-8 place-items-center rounded-lg border text-base transition cursor-pointer"
                                    x-text="ico"></button>
                        </template>
                    </div>
                </div>

                <div class="rounded-xl border border-gray-200 bg-[#FAFAFA] p-3.5 space-y-3">
                    <label class="flex items-center justify-between gap-3 cursor-pointer">
                        <div>
                            <p class="text-xs font-semibold text-[#111827]">Peringatan Sensitif</p>
                            <p class="text-[11px] text-[#6B7280]">Tampilkan pengingat khusus saat mitra memilih kategori ini.</p>
                        </div>
                        <input type="hidden" name="peringatan_sensitif" :value="formTambah.peringatan_sensitif ? '1' : '0'">
                        <button type="button" @click="formTambah.peringatan_sensitif = !formTambah.peringatan_sensitif"
                                :class="formTambah.peringatan_sensitif ? 'bg-[#0B3B24]' : 'bg-[#D1D5DB]'"
                                class="relative inline-flex h-6 w-11 shrink-0 items-center rounded-full p-0.5 transition-colors cursor-pointer">
                            <span :class="formTambah.peringatan_sensitif ? 'translate-x-5' : 'translate-x-0'"
                                  class="inline-block h-5 w-5 transform rounded-full bg-white shadow-xs transition"></span>
                        </button>
                    </label>

                    <div x-show="formTambah.peringatan_sensitif" x-transition>
                        <label class="block text-[11px] font-semibold text-[#374151] mb-1">Pesan Peringatan (opsional)</label>
                        <textarea name="pesan_peringatan" x-model="formTambah.pesan_peringatan" rows="2" maxlength="300"
                                  placeholder="Contoh: Pastikan makanan masih layak olah dan bebas bau menyengat."
                                  class="w-full rounded-lg border border-gray-200 bg-white px-3 py-2 text-xs text-[#111827] focus:border-[#0B3B24] focus:outline-none"></textarea>
                    </div>
                </div>

                <input type="hidden" name="urutan" :value="formTambah.urutan">

                <div class="flex items-center justify-end gap-2.5 pt-2">
                    <button type="button" @click="tutupModal()"
                            class="rounded-xl border border-gray-200 px-4 py-2 text-xs font-semibold text-[#4B5563] hover:bg-gray-50 cursor-pointer">
                        Batal
                    </button>
                    <button type="submit"
                            class="rounded-xl bg-[#0B3B24] px-4 py-2 text-xs font-semibold text-white hover:bg-[#082B1A] cursor-pointer">
                        Simpan Kategori
                    </button>
                </div>
            </form>
        </div>
    </div>

    {{-- ================= MODAL EDIT KATEGORI ================= --}}
    <div x-cloak x-show="editTerbuka" x-transition.opacity
         class="fixed inset-0 z-50 flex items-center justify-center p-4" role="dialog" aria-modal="true">
        <div @click="tutupModal()" class="absolute inset-0 bg-black/40 backdrop-blur-xs"></div>

        <div class="relative w-full max-w-lg rounded-2xl bg-white shadow-2xl border border-gray-100 overflow-hidden">
            <div class="flex items-center justify-between border-b border-gray-100 px-6 py-4">
                <div>
                    <h2 class="font-heading text-lg font-bold text-[#0F2419]">Ubah Kategori</h2>
                    <p class="text-xs text-[#6B7280]">Perbarui nama, kelompok, atau pesan peringatan sensitif.</p>
                </div>
                <button type="button" @click="tutupModal()" class="grid h-8 w-8 place-items-center rounded-lg text-gray-400 hover:bg-gray-100 hover:text-gray-700 cursor-pointer">
                    <span class="material-symbols-outlined text-[20px]">close</span>
                </button>
            </div>

            <form :action="'{{ url('/admin/kategori') }}/' + formEdit.id" method="POST" class="p-6 space-y-4">
                @csrf
                @method('PUT')

                <div>
                    <label class="block text-xs font-semibold text-[#374151] mb-1.5">Kelompok Kategori</label>
                    <select name="tipe" x-model="formEdit.tipe" required
                            class="w-full rounded-xl border border-gray-200 bg-[#FAFAFA] px-3.5 py-2.5 text-sm font-medium text-[#111827] focus:border-[#0B3B24] focus:outline-none focus:ring-2 focus:ring-[#0B3B24]/15">
                        <option value="dimakan">Konsumsi Manusia</option>
                        <option value="olahan_dapur">Olahan Dapur</option>
                    </select>
                </div>

                <div class="grid grid-cols-1 sm:grid-cols-4 gap-3">
                    <div class="sm:col-span-3">
                        <label class="block text-xs font-semibold text-[#374151] mb-1.5">Nama Kategori</label>
                        <input type="text" name="nama" x-model="formEdit.nama" required maxlength="60"
                               class="w-full rounded-xl border border-gray-200 bg-[#FAFAFA] px-3.5 py-2.5 text-sm text-[#111827] focus:border-[#0B3B24] focus:outline-none focus:ring-2 focus:ring-[#0B3B24]/15">
                    </div>
                    <div>
                        <label class="block text-xs font-semibold text-[#374151] mb-1.5">Ikon</label>
                        <input type="text" name="icon" x-model="formEdit.icon" maxlength="12"
                               class="w-full rounded-xl border border-gray-200 bg-[#FAFAFA] px-3 py-2.5 text-center text-base focus:border-[#0B3B24] focus:outline-none">
                    </div>
                </div>

                <div>
                    <p class="text-[11px] font-medium text-[#6B7280] mb-1.5">Pilih cepat ikon:</p>
                    <div class="flex flex-wrap gap-1.5">
                        <template x-for="ico in daftarIkonCepat" :key="ico">
                            <button type="button" @click="formEdit.icon = ico"
                                    :class="formEdit.icon === ico ? 'border-[#0B3B24] bg-[#E9EFEA]' : 'border-gray-200 bg-white hover:bg-gray-50'"
                                    class="grid h-8 w-8 place-items-center rounded-lg border text-base transition cursor-pointer"
                                    x-text="ico"></button>
                        </template>
                    </div>
                </div>

                <div class="rounded-xl border border-gray-200 bg-[#FAFAFA] p-3.5 space-y-3">
                    <label class="flex items-center justify-between gap-3 cursor-pointer">
                        <div>
                            <p class="text-xs font-semibold text-[#111827]">Peringatan Sensitif</p>
                            <p class="text-[11px] text-[#6B7280]">Aktifkan pengingat khusus untuk kategori ini.</p>
                        </div>
                        <input type="hidden" name="peringatan_sensitif" :value="formEdit.peringatan_sensitif ? '1' : '0'">
                        <button type="button" @click="formEdit.peringatan_sensitif = !formEdit.peringatan_sensitif"
                                :class="formEdit.peringatan_sensitif ? 'bg-[#0B3B24]' : 'bg-[#D1D5DB]'"
                                class="relative inline-flex h-6 w-11 shrink-0 items-center rounded-full p-0.5 transition-colors cursor-pointer">
                            <span :class="formEdit.peringatan_sensitif ? 'translate-x-5' : 'translate-x-0'"
                                  class="inline-block h-5 w-5 transform rounded-full bg-white shadow-xs transition"></span>
                        </button>
                    </label>

                    <div x-show="formEdit.peringatan_sensitif" x-transition>
                        <label class="block text-[11px] font-semibold text-[#374151] mb-1">Pesan Peringatan (opsional)</label>
                        <textarea name="pesan_peringatan" x-model="formEdit.pesan_peringatan" rows="2" maxlength="300"
                                  placeholder="Contoh: Pastikan makanan masih layak konsumsi atau olah sebelum diserahkan."
                                  class="w-full rounded-lg border border-gray-200 bg-white px-3 py-2 text-xs text-[#111827] focus:border-[#0B3B24] focus:outline-none"></textarea>
                    </div>
                </div>

                <input type="hidden" name="tujuan_id" :value="formEdit.tujuan_id">
                <input type="hidden" name="harga_per_kg" :value="formEdit.harga_per_kg">
                <input type="hidden" name="urutan" :value="formEdit.urutan">

                <div class="flex items-center justify-end gap-2.5 pt-2">
                    <button type="button" @click="tutupModal()"
                            class="rounded-xl border border-gray-200 px-4 py-2 text-xs font-semibold text-[#4B5563] hover:bg-gray-50 cursor-pointer">
                        Batal
                    </button>
                    <button type="submit"
                            class="rounded-xl bg-[#0B3B24] px-4 py-2 text-xs font-semibold text-white hover:bg-[#082B1A] cursor-pointer">
                        Simpan Perubahan
                    </button>
                </div>
            </form>
        </div>
    </div>

    {{-- ================= MODAL HAPUS KATEGORI ================= --}}
    <div x-cloak x-show="hapusTerbuka" x-transition.opacity
         class="fixed inset-0 z-50 flex items-center justify-center p-4" role="dialog" aria-modal="true">
        <div @click="tutupModal()" class="absolute inset-0 bg-black/40 backdrop-blur-xs"></div>

        <div class="relative w-full max-w-md rounded-2xl bg-white p-6 shadow-2xl border border-gray-100 space-y-4">
            <div class="flex items-start gap-3">
                <div class="grid h-10 w-10 shrink-0 place-items-center rounded-xl bg-red-50 text-red-600">
                    <span class="material-symbols-outlined text-[22px]">delete</span>
                </div>
                <div>
                    <h3 class="font-heading text-base font-bold text-[#111827]">Hapus Kategori?</h3>
                    <p class="mt-1 text-xs text-[#6B7280]">
                        Kategori <span class="font-semibold text-[#111827]" x-text="itemHapus.nama"></span> akan dihapus permanen.
                    </p>
                    <p x-show="itemHapus.jumlah_produk > 0" class="mt-2 rounded-lg bg-amber-50 px-3 py-2 text-xs font-medium text-amber-800">
                        Kategori ini masih dipakai oleh <span class="font-bold" x-text="itemHapus.jumlah_produk"></span> produk dan disarankan untuk dinonaktifkan saja.
                    </p>
                </div>
            </div>

            <form :action="'{{ url('/admin/kategori') }}/' + itemHapus.id" method="POST" class="flex items-center justify-end gap-2.5 pt-2">
                @csrf
                @method('DELETE')
                <button type="button" @click="tutupModal()"
                        class="rounded-xl border border-gray-200 px-4 py-2 text-xs font-semibold text-[#4B5563] hover:bg-gray-50 cursor-pointer">
                    Batal
                </button>
                <button type="submit"
                        class="rounded-xl bg-red-600 px-4 py-2 text-xs font-semibold text-white hover:bg-red-700 cursor-pointer">
                    Ya, Hapus
                </button>
            </form>
        </div>
    </div>

</div>
@endsection
