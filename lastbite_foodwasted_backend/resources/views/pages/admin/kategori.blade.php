@extends('layout.admin')

@section('title', 'Kategori Produk')

@section('content')
@php
    $baris = $kategoris
        ->filter(fn ($k) => in_array($k->tipe, ['dimakan', 'olahan_dapur']) || $k->nama === 'Olahan Dapur')
        ->unique(fn ($k) => mb_strtolower(trim($k->nama)))
        ->values();

    $daftarIkon = ['🥐','🍞','🥪','🥗','🥣','🍎','🍱','🧋','🧃','☕','🍰','🍜','🍛','🍗','🍟','🥟','🧺'];
    $kuotaAktif = $kuotaAktif ?? [
        'dimakan'      => $baris->where('aktif', true)->where('tipe', 'dimakan')->count(),
        'olahan_dapur' => $baris->where('aktif', true)->where('tipe', 'olahan_dapur')->count(),
    ];
    $batasAktif = (int) ($batasAktif ?? \App\Models\Kategori::MAX_AKTIF_PER_TIPE);

    $bagian = [
        [
            'tipe'        => 'dimakan',
            'judul'       => 'Konsumsi Manusia',
            'deskripsi'   => 'Kategori makanan dan minuman layak makan yang tampil untuk pelanggan.',
            'ikon'        => 'restaurant',
            'terpakai'    => (int) ($kuotaAktif['dimakan'] ?? 0),
            'items'       => $baris->where('tipe', 'dimakan')->values(),
            'aksenCard'   => 'border-[#A7C957]/45',
            'aksenHeader' => 'bg-[#F4F9EE] border-b border-[#A7C957]/30',
            'aksenIkon'   => 'bg-[#2F5D34] text-white',
            'aksenKuota'  => 'text-[#2F5D34]',
        ],
        [
            'tipe'        => 'olahan_dapur',
            'judul'       => 'Olahan Dapur',
            'deskripsi'   => 'Kategori bahan olahan dapur atau produk yang dialihkan setelah kedaluwarsa.',
            'ikon'        => 'recycling',
            'terpakai'    => (int) ($kuotaAktif['olahan_dapur'] ?? 0),
            'items'       => $baris->where('tipe', 'olahan_dapur')->values(),
            'aksenCard'   => 'border-amber-200',
            'aksenHeader' => 'bg-amber-50/80 border-b border-amber-200',
            'aksenIkon'   => 'bg-amber-600 text-white',
            'aksenKuota'  => 'text-amber-900',
        ],
    ];
@endphp

<div class="space-y-6"
     x-data="{
        kuota: @js($kuotaAktif),
        batas: {{ $batasAktif }},
        clientError: '',
        tambahTerbuka: false,
        tambah: { nama: '', icon: '', tipe: 'dimakan', peringatan_sensitif: false, pesan_peringatan: '' },
        editTerbuka: false,
        edit: { id: '', nama: '', icon: '', tipe: 'dimakan', tipe_asal: 'dimakan', aktif: true, produk: 0, peringatan_sensitif: false, pesan_peringatan: '' },
        hapusTerbuka: false,
        hapusTarget: { id: '', nama: '', produk: 0 },
        labelTipe(t) { return t === 'olahan_dapur' ? 'Olahan Dapur' : 'Konsumsi Manusia'; },
        kuotaPenuh(t) { return (this.kuota[t] || 0) >= this.batas; },
        pesanPenuh(t) { return 'Kategori ' + this.labelTipe(t) + ' sudah mencapai batas maksimal ' + this.batas + '.'; },
        get tambahPenuh() { return this.kuotaPenuh(this.tambah.tipe); },
        get editTipePenuh() { return this.edit.aktif && this.edit.tipe !== this.edit.tipe_asal && this.kuotaPenuh(this.edit.tipe); },
        openTambah(tipeAwal) {
            this.clientError = '';
            const t = tipeAwal || (this.kuotaPenuh('dimakan') && !this.kuotaPenuh('olahan_dapur') ? 'olahan_dapur' : 'dimakan');
            if (this.kuotaPenuh(t)) {
                this.clientError = this.pesanPenuh(t);
                return;
            }
            this.tambah = { nama: '', icon: '', tipe: t, peringatan_sensitif: false, pesan_peringatan: '' };
            this.tambahTerbuka = true;
            document.body.classList.add('overflow-hidden');
        },
        closeTambah() { this.tambahTerbuka = false; document.body.classList.remove('overflow-hidden'); },
        openEdit(k) {
            this.clientError = '';
            this.edit = { ...k, tipe_asal: k.tipe };
            this.editTerbuka = true;
            document.body.classList.add('overflow-hidden');
        },
        closeEdit() { this.editTerbuka = false; document.body.classList.remove('overflow-hidden'); },
        openHapus(k) {
            this.clientError = '';
            this.hapusTarget = k;
            this.hapusTerbuka = true;
            document.body.classList.add('overflow-hidden');
        },
        closeHapus() { this.hapusTerbuka = false; document.body.classList.remove('overflow-hidden'); },
        cekAktifkan(e, tipe) {
            if (this.kuotaPenuh(tipe)) {
                e.preventDefault();
                this.clientError = this.pesanPenuh(tipe);
            }
        }
     }">

    {{-- Header Halaman --}}
    <div class="flex flex-col lg:flex-row lg:items-center justify-between gap-4">
        <div>
            <h1 class="text-2xl sm:text-3xl font-extrabold text-[#1F3B23]">Kategori Produk</h1>
            <p class="text-base text-[#3E5C42] mt-1">
                Kelola kategori produk beserta pengaturan peringatan sensitif yang tampil di aplikasi.
            </p>
            <p class="mt-2 text-sm font-bold text-[#2F5D34]">
                Terpakai: Konsumsi Manusia {{ $kuotaAktif['dimakan'] ?? 0 }}/{{ $batasAktif }}
                &bull;
                Olahan Dapur {{ $kuotaAktif['olahan_dapur'] ?? 0 }}/{{ $batasAktif }}
            </p>
        </div>
    </div>

    {{-- Pesan Status --}}
    @if (session('success'))
        <div class="rounded-2xl border border-green-300 bg-green-50 px-5 py-3.5 text-sm sm:text-base font-bold text-green-800">
            {{ session('success') }}
        </div>
    @endif
    @if (session('error'))
        <div class="rounded-2xl border border-red-300 bg-red-50 px-5 py-3.5 text-sm sm:text-base font-bold text-red-800">
            {{ session('error') }}
        </div>
    @endif
    @if ($errors->any())
        <div class="rounded-2xl border border-red-300 bg-red-50 px-5 py-3.5 text-sm sm:text-base font-bold text-red-800">
            {{ $errors->first() }}
        </div>
    @endif
    <div x-cloak x-show="clientError" class="rounded-2xl border border-red-300 bg-red-50 px-5 py-3.5 text-sm sm:text-base font-bold text-red-800" x-text="clientError"></div>

    {{-- Datalist ikon --}}
    <datalist id="daftar-ikon">
        @foreach ($daftarIkon as $e)
            <option value="{{ $e }}">
        @endforeach
    </datalist>

    {{-- Dua Bagian Kategori: Konsumsi Manusia & Olahan Dapur --}}
    @foreach ($bagian as $sec)
        @php
            $penuh = $sec['terpakai'] >= $batasAktif;
        @endphp
        <section class="rounded-3xl bg-white shadow-sm border {{ $sec['aksenCard'] }} overflow-hidden">
            {{-- Header Bagian --}}
            <div class="px-5 py-5 sm:px-6 {{ $sec['aksenHeader'] }} flex flex-col md:flex-row md:items-center justify-between gap-4">
                <div class="flex items-start gap-3.5">
                    <div class="grid h-12 w-12 shrink-0 place-items-center rounded-2xl {{ $sec['aksenIkon'] }}">
                        <span class="material-symbols-outlined text-2xl">{{ $sec['ikon'] }}</span>
                    </div>
                    <div>
                        <div class="flex flex-wrap items-baseline gap-x-3 gap-y-1">
                            <h2 class="text-lg sm:text-xl font-extrabold text-[#1F3B23]">{{ $sec['judul'] }}</h2>
                            <span class="text-sm sm:text-base font-bold {{ $penuh ? 'text-red-700' : $sec['aksenKuota'] }}">
                                Terpakai {{ $sec['terpakai'] }}/{{ $batasAktif }}
                            </span>
                        </div>
                        <p class="text-sm text-[#3E5C42] mt-0.5">{{ $sec['deskripsi'] }}</p>
                    </div>
                </div>

                <div class="flex flex-col sm:items-end gap-1.5 shrink-0">
                    @if ($penuh)
                        <button type="button" disabled
                                class="inline-flex min-h-[44px] items-center justify-center gap-2 rounded-xl bg-gray-200 px-5 py-2.5 text-sm font-bold text-gray-500 cursor-not-allowed">
                            <span class="material-symbols-outlined text-[20px]">add</span>
                            Tambah Kategori
                        </button>
                        <p class="text-sm font-semibold text-red-700">
                            Sudah penuh ({{ $batasAktif }}/{{ $batasAktif }}). Nonaktifkan salah satu untuk menambah.
                        </p>
                    @else
                        <button type="button" @click="openTambah('{{ $sec['tipe'] }}')"
                                class="inline-flex min-h-[44px] cursor-pointer items-center justify-center gap-2 rounded-xl bg-[#2F5D34] px-5 py-2.5 text-sm font-bold text-white shadow-sm hover:bg-[#234827] transition">
                            <span class="material-symbols-outlined text-[20px]">add</span>
                            Tambah Kategori
                        </button>
                    @endif
                </div>
            </div>

            {{-- Tabel Desktop / Tablet --}}
            <div class="hidden lg:block overflow-x-auto">
                <table class="w-full text-left">
                    <thead class="bg-[#F8F6F2] border-b border-gray-200 text-sm font-bold text-[#2F5D34]">
                        <tr>
                            <th class="px-6 py-4">Nama Kategori</th>
                            <th class="px-4 py-4">Produk</th>
                            <th class="px-4 py-4">
                                <div>Peringatan Sensitif</div>
                                <div class="text-xs font-medium text-[#4E7554]">Peringatan sebelum pembeli melihat produk</div>
                            </th>
                            <th class="px-4 py-4">Status</th>
                            <th class="px-6 py-4 text-right">Aksi</th>
                        </tr>
                    </thead>
                    <tbody class="divide-y divide-gray-100">
                        @forelse ($sec['items'] as $k)
                            @php $jmlProduk = (int) ($jumlahProduk[$k->id] ?? 0); @endphp
                            <tr class="hover:bg-[#FAF9F5] transition {{ $k->aktif ? '' : 'opacity-70 bg-gray-50/50' }}">
                                <td class="px-6 py-5">
                                    <div class="text-base font-bold text-[#1F3B23]">
                                        {{ $k->icon ? $k->icon . ' ' : '' }}{{ $k->nama }}
                                    </div>
                                    @if ($k->peringatan_sensitif && $k->pesan_peringatan)
                                        <p class="mt-1 text-sm text-[#4E7554]">
                                            Pesan khusus: {{ $k->pesan_peringatan }}
                                        </p>
                                    @endif
                                </td>

                                <td class="px-4 py-5 text-base font-semibold text-[#1F3B23]">
                                    <span class="inline-flex items-center gap-1.5">
                                        <span class="material-symbols-outlined text-[18px] text-[#4E7554]">inventory_2</span>
                                        {{ $jmlProduk }} produk
                                    </span>
                                </td>

                                <td class="px-4 py-5">
                                    <form action="{{ route('admin.kategori.toggleSensitif', $k->id) }}" method="POST" class="inline-block">
                                        @csrf
                                        <button type="submit"
                                                title="Klik untuk ubah Peringatan Sensitif"
                                                class="inline-flex min-h-[44px] cursor-pointer items-center gap-3 rounded-xl border px-3.5 py-2 text-sm font-bold transition {{ $k->peringatan_sensitif ? 'border-red-300 bg-red-50 text-red-800 hover:bg-red-100' : 'border-gray-300 bg-white text-gray-700 hover:bg-gray-100' }}">
                                            <span class="relative inline-flex h-5 w-9 shrink-0 items-center rounded-full transition {{ $k->peringatan_sensitif ? 'bg-red-600' : 'bg-gray-400' }}">
                                                <span class="inline-block h-3.5 w-3.5 transform rounded-full bg-white transition {{ $k->peringatan_sensitif ? 'translate-x-4' : 'translate-x-0.5' }}"></span>
                                            </span>
                                            <span>{{ $k->peringatan_sensitif ? 'Aktif' : 'Nonaktif' }}</span>
                                        </button>
                                    </form>
                                </td>

                                <td class="px-4 py-5">
                                    @if ($k->aktif)
                                        <span class="inline-flex items-center gap-2 text-base font-bold text-green-800">
                                            <span class="h-2.5 w-2.5 rounded-full bg-green-600"></span>
                                            Aktif
                                        </span>
                                    @else
                                        <span class="inline-flex items-center gap-2 text-base font-semibold text-gray-600">
                                            <span class="h-2.5 w-2.5 rounded-full bg-gray-400"></span>
                                            Nonaktif
                                        </span>
                                    @endif
                                </td>

                                <td class="px-6 py-5">
                                    <div class="flex items-center justify-end gap-2">
                                        <button type="button"
                                                @click="openEdit(@js([
                                                    'id' => $k->id,
                                                    'nama' => $k->nama,
                                                    'icon' => $k->icon ?? '',
                                                    'tipe' => $k->tipe,
                                                    'aktif' => (bool) $k->aktif,
                                                    'produk' => $jmlProduk,
                                                    'peringatan_sensitif' => (bool) $k->peringatan_sensitif,
                                                    'pesan_peringatan' => $k->pesan_peringatan ?? '',
                                                ]))"
                                                class="inline-flex min-h-[44px] cursor-pointer items-center gap-1.5 rounded-xl border border-[#2F5D34]/25 bg-[#F4F9EE] px-4 py-2 text-sm font-bold text-[#2F5D34] hover:bg-[#E4F0D5] transition">
                                            <span class="material-symbols-outlined text-[18px]">edit</span>
                                            Ubah
                                        </button>

                                        <form action="{{ route('admin.kategori.toggle', $k->id) }}" method="POST"
                                              @if (! $k->aktif) @submit="cekAktifkan($event, '{{ $k->tipe }}')" @endif>
                                            @csrf
                                            <button type="submit"
                                                    class="inline-flex min-h-[44px] cursor-pointer items-center gap-1.5 rounded-xl border px-4 py-2 text-sm font-bold transition {{ $k->aktif ? 'border-amber-300 bg-amber-50 text-amber-900 hover:bg-amber-100' : 'border-emerald-300 bg-emerald-50 text-emerald-800 hover:bg-emerald-100' }}">
                                                <span class="material-symbols-outlined text-[18px]">{{ $k->aktif ? 'visibility_off' : 'check_circle' }}</span>
                                                {{ $k->aktif ? 'Nonaktifkan' : 'Aktifkan' }}
                                            </button>
                                        </form>

                                        <button type="button"
                                                @click="openHapus(@js(['id' => $k->id, 'nama' => $k->nama, 'produk' => $jmlProduk]))"
                                                class="inline-flex min-h-[44px] cursor-pointer items-center gap-1.5 rounded-xl bg-red-600 px-4 py-2 text-sm font-bold text-white hover:bg-red-700 transition">
                                            <span class="material-symbols-outlined text-[18px]">delete</span>
                                            Hapus
                                        </button>
                                    </div>
                                </td>
                            </tr>
                        @empty
                            <tr>
                                <td colspan="5" class="px-6 py-10 text-center text-base text-[#4E7554]">
                                    Belum ada kategori di bagian {{ $sec['judul'] }}.
                                </td>
                            </tr>
                        @endforelse
                    </tbody>
                </table>
            </div>

            {{-- Tampilan Layar Kecil / Mobile --}}
            <div class="lg:hidden divide-y divide-gray-100">
                @forelse ($sec['items'] as $k)
                    @php $jmlProduk = (int) ($jumlahProduk[$k->id] ?? 0); @endphp
                    <div class="p-5 space-y-4 {{ $k->aktif ? '' : 'opacity-75 bg-gray-50/50' }}">
                        <div class="flex items-start justify-between gap-3">
                            <div>
                                <h3 class="text-base font-bold text-[#1F3B23]">
                                    {{ $k->icon ? $k->icon . ' ' : '' }}{{ $k->nama }}
                                </h3>
                                <p class="mt-1 text-sm font-semibold text-[#3E5C42]">
                                    {{ $jmlProduk }} produk
                                </p>
                            </div>
                            @if ($k->aktif)
                                <span class="inline-flex items-center gap-1.5 text-sm font-bold text-green-800">
                                    <span class="h-2.5 w-2.5 rounded-full bg-green-600"></span>
                                    Aktif
                                </span>
                            @else
                                <span class="inline-flex items-center gap-1.5 text-sm font-semibold text-gray-600">
                                    <span class="h-2.5 w-2.5 rounded-full bg-gray-400"></span>
                                    Nonaktif
                                </span>
                            @endif
                        </div>

                        <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-2 rounded-2xl bg-[#F8F6F2] p-3.5">
                            <div>
                                <p class="text-sm font-bold text-[#1F3B23]">Peringatan Sensitif</p>
                                <p class="text-xs text-[#4E7554]">Peringatan sebelum pembeli melihat produk</p>
                            </div>
                            <form action="{{ route('admin.kategori.toggleSensitif', $k->id) }}" method="POST">
                                @csrf
                                <button type="submit"
                                        class="inline-flex min-h-[44px] cursor-pointer items-center gap-3 rounded-xl border px-3.5 py-2 text-sm font-bold transition {{ $k->peringatan_sensitif ? 'border-red-300 bg-red-50 text-red-800 hover:bg-red-100' : 'border-gray-300 bg-white text-gray-700 hover:bg-gray-100' }}">
                                    <span class="relative inline-flex h-5 w-9 shrink-0 items-center rounded-full transition {{ $k->peringatan_sensitif ? 'bg-red-600' : 'bg-gray-400' }}">
                                        <span class="inline-block h-3.5 w-3.5 transform rounded-full bg-white transition {{ $k->peringatan_sensitif ? 'translate-x-4' : 'translate-x-0.5' }}"></span>
                                    </span>
                                    <span>{{ $k->peringatan_sensitif ? 'Aktif' : 'Nonaktif' }}</span>
                                </button>
                            </form>
                        </div>

                        <div class="flex flex-wrap gap-2">
                            <button type="button"
                                    @click="openEdit(@js([
                                        'id' => $k->id,
                                        'nama' => $k->nama,
                                        'icon' => $k->icon ?? '',
                                        'tipe' => $k->tipe,
                                        'aktif' => (bool) $k->aktif,
                                        'produk' => $jmlProduk,
                                        'peringatan_sensitif' => (bool) $k->peringatan_sensitif,
                                        'pesan_peringatan' => $k->pesan_peringatan ?? '',
                                    ]))"
                                    class="inline-flex min-h-[44px] flex-1 cursor-pointer items-center justify-center gap-1.5 rounded-xl border border-[#2F5D34]/25 bg-[#F4F9EE] px-4 py-2 text-sm font-bold text-[#2F5D34] hover:bg-[#E4F0D5] transition">
                                <span class="material-symbols-outlined text-[18px]">edit</span>
                                Ubah
                            </button>

                            <form action="{{ route('admin.kategori.toggle', $k->id) }}" method="POST" class="flex-1"
                                  @if (! $k->aktif) @submit="cekAktifkan($event, '{{ $k->tipe }}')" @endif>
                                @csrf
                                <button type="submit"
                                        class="w-full inline-flex min-h-[44px] cursor-pointer items-center justify-center gap-1.5 rounded-xl border px-4 py-2 text-sm font-bold transition {{ $k->aktif ? 'border-amber-300 bg-amber-50 text-amber-900 hover:bg-amber-100' : 'border-emerald-300 bg-emerald-50 text-emerald-800 hover:bg-emerald-100' }}">
                                    {{ $k->aktif ? 'Nonaktifkan' : 'Aktifkan' }}
                                </button>
                            </form>

                            <button type="button"
                                    @click="openHapus(@js(['id' => $k->id, 'nama' => $k->nama, 'produk' => $jmlProduk]))"
                                    class="inline-flex min-h-[44px] flex-1 cursor-pointer items-center justify-center gap-1.5 rounded-xl bg-red-600 px-4 py-2 text-sm font-bold text-white hover:bg-red-700 transition">
                                <span class="material-symbols-outlined text-[18px]">delete</span>
                                Hapus
                            </button>
                        </div>
                    </div>
                @empty
                    <div class="p-8 text-center text-base text-[#4E7554]">
                        Belum ada kategori di bagian {{ $sec['judul'] }}.
                    </div>
                @endforelse
            </div>
        </section>
    @endforeach

    {{-- Modal Tambah Kategori --}}
    <div x-cloak x-show="tambahTerbuka" class="fixed inset-0 z-50 flex items-center justify-center p-4" role="dialog" aria-modal="true">
        <div @click="closeTambah()" class="absolute inset-0 bg-[#10260F]/60 backdrop-blur-sm"></div>
        <div class="relative w-full max-w-md rounded-3xl bg-white p-6 shadow-2xl">
            <div class="flex items-start justify-between mb-4">
                <h3 class="text-xl font-extrabold text-[#1F3B23]">Tambah Kategori</h3>
                <button type="button" @click="closeTambah()" class="inline-flex h-10 w-10 cursor-pointer items-center justify-center rounded-full text-gray-500 hover:bg-gray-100">
                    <span class="material-symbols-outlined">close</span>
                </button>
            </div>
            <form action="{{ route('admin.kategori.simpan') }}" method="POST" class="space-y-4">
                @csrf
                <div>
                    <label class="block text-sm font-bold text-[#2F5D34] mb-1">Nama Kategori</label>
                    <input type="text" name="nama" required maxlength="100" x-model="tambah.nama"
                           placeholder="Contoh: Minuman Segar"
                           class="w-full min-h-[44px] rounded-xl border border-gray-300 bg-[#F8F6F2] px-3.5 py-2.5 text-base font-semibold text-[#1F3B23] focus:border-[#2F5D34] focus:ring-2 focus:ring-[#A7C957]/30">
                </div>
                <div class="grid grid-cols-1 sm:grid-cols-2 gap-3">
                    <div>
                        <label class="block text-sm font-bold text-[#2F5D34] mb-1">Ikon (Emoji)</label>
                        <input type="text" name="icon" maxlength="16" list="daftar-ikon" x-model="tambah.icon"
                               placeholder="Contoh: 🥐"
                               class="w-full min-h-[44px] rounded-xl border border-gray-300 bg-[#F8F6F2] px-3.5 py-2.5 text-base font-semibold text-[#1F3B23] focus:border-[#2F5D34] focus:ring-2 focus:ring-[#A7C957]/30">
                    </div>
                    <div>
                        <label class="block text-sm font-bold text-[#2F5D34] mb-1">Tipe Kategori</label>
                        <select name="tipe" required x-model="tambah.tipe"
                                class="w-full min-h-[44px] rounded-xl border border-gray-300 bg-[#F8F6F2] px-3.5 py-2.5 text-sm font-semibold text-[#1F3B23] focus:border-[#2F5D34] focus:ring-2 focus:ring-[#A7C957]/30">
                            <option value="dimakan">Konsumsi Manusia ({{ $kuotaAktif['dimakan'] ?? 0 }}/{{ $batasAktif }})</option>
                            <option value="olahan_dapur">Olahan Dapur ({{ $kuotaAktif['olahan_dapur'] ?? 0 }}/{{ $batasAktif }})</option>
                        </select>
                    </div>
                </div>

                <div x-show="tambahPenuh" class="rounded-xl border border-red-200 bg-red-50 px-4 py-3 text-sm font-bold text-red-700" x-text="pesanPenuh(tambah.tipe)"></div>

                <div class="rounded-2xl border border-red-200 bg-red-50/70 p-4 space-y-3">
                    <label class="flex items-center justify-between gap-3 cursor-pointer">
                        <div>
                            <span class="block text-sm font-extrabold text-[#1F3B23]">Aktifkan Peringatan Sensitif</span>
                            <span class="block text-xs text-[#3E5C42] mt-0.5">Pembeli akan melihat pesan peringatan sebelum membuka kategori ini.</span>
                        </div>
                        <input type="checkbox" name="peringatan_sensitif" value="1"
                               x-model="tambah.peringatan_sensitif"
                               class="h-6 w-6 cursor-pointer rounded border-gray-300 text-red-600 focus:ring-red-500">
                    </label>

                    <div x-show="tambah.peringatan_sensitif">
                        <label class="block text-sm font-bold text-[#2F5D34] mb-1">Pesan Peringatan (Opsional)</label>
                        <textarea name="pesan_peringatan" rows="2" maxlength="500"
                                  x-model="tambah.pesan_peringatan"
                                  placeholder="Kosongkan untuk memakai pesan peringatan bawaan aplikasi."
                                  class="w-full rounded-xl border border-gray-300 bg-white px-3.5 py-2.5 text-sm font-medium text-[#1F3B23] focus:border-red-400 focus:ring-2 focus:ring-red-200"></textarea>
                    </div>
                </div>

                <div class="flex justify-end gap-2 pt-2">
                    <button type="button" @click="closeTambah()" class="min-h-[44px] cursor-pointer rounded-xl bg-gray-100 px-5 py-2.5 text-sm font-bold text-gray-800 hover:bg-gray-200 transition">Batal</button>
                    <button type="submit" :disabled="tambahPenuh"
                            :class="tambahPenuh ? 'opacity-50 cursor-not-allowed' : 'cursor-pointer hover:bg-[#234827]'"
                            class="min-h-[44px] rounded-xl bg-[#2F5D34] px-6 py-2.5 text-sm font-bold text-white transition">Simpan</button>
                </div>
            </form>
        </div>
    </div>

    {{-- Modal Ubah Kategori --}}
    <div x-cloak x-show="editTerbuka" class="fixed inset-0 z-50 flex items-center justify-center p-4" role="dialog" aria-modal="true">
        <div @click="closeEdit()" class="absolute inset-0 bg-[#10260F]/60 backdrop-blur-sm"></div>
        <div class="relative w-full max-w-md rounded-3xl bg-white p-6 shadow-2xl">
            <div class="flex items-start justify-between mb-4">
                <h3 class="text-xl font-extrabold text-[#1F3B23]">Ubah Kategori</h3>
                <button type="button" @click="closeEdit()" class="inline-flex h-10 w-10 cursor-pointer items-center justify-center rounded-full text-gray-500 hover:bg-gray-100">
                    <span class="material-symbols-outlined">close</span>
                </button>
            </div>
            <form :action="'/admin/kategori/' + edit.id" method="POST" class="space-y-4">
                @csrf
                @method('PUT')
                <div>
                    <label class="block text-sm font-bold text-[#2F5D34] mb-1">Nama Kategori</label>
                    <input type="text" name="nama" required maxlength="100" x-model="edit.nama"
                           class="w-full min-h-[44px] rounded-xl border border-gray-300 bg-[#F8F6F2] px-3.5 py-2.5 text-base font-semibold text-[#1F3B23] focus:border-[#2F5D34] focus:ring-2 focus:ring-[#A7C957]/30">
                    <p class="mt-1 text-sm text-[#3E5C42]" x-show="edit.produk > 0">
                        Mengubah nama ikut memperbarui <b x-text="edit.produk"></b> produk yang memakai kategori ini.
                    </p>
                </div>
                <div class="grid grid-cols-1 sm:grid-cols-2 gap-3">
                    <div>
                        <label class="block text-sm font-bold text-[#2F5D34] mb-1">Ikon (Emoji)</label>
                        <input type="text" name="icon" maxlength="16" list="daftar-ikon" x-model="edit.icon"
                               class="w-full min-h-[44px] rounded-xl border border-gray-300 bg-[#F8F6F2] px-3.5 py-2.5 text-base font-semibold text-[#1F3B23] focus:border-[#2F5D34] focus:ring-2 focus:ring-[#A7C957]/30">
                    </div>
                    <div>
                        <label class="block text-sm font-bold text-[#2F5D34] mb-1">Tipe Kategori</label>
                        <select name="tipe" required x-model="edit.tipe"
                                class="w-full min-h-[44px] rounded-xl border border-gray-300 bg-[#F8F6F2] px-3.5 py-2.5 text-sm font-semibold text-[#1F3B23] focus:border-[#2F5D34] focus:ring-2 focus:ring-[#A7C957]/30">
                            <option value="dimakan">Konsumsi Manusia ({{ $kuotaAktif['dimakan'] ?? 0 }}/{{ $batasAktif }})</option>
                            <option value="olahan_dapur">Olahan Dapur ({{ $kuotaAktif['olahan_dapur'] ?? 0 }}/{{ $batasAktif }})</option>
                        </select>
                    </div>
                </div>

                <div x-show="editTipePenuh" class="rounded-xl border border-red-200 bg-red-50 px-4 py-3 text-sm font-bold text-red-700" x-text="pesanPenuh(edit.tipe)"></div>

                <div class="rounded-2xl border border-red-200 bg-red-50/70 p-4 space-y-3">
                    <label class="flex items-center justify-between gap-3 cursor-pointer">
                        <div>
                            <span class="block text-sm font-extrabold text-[#1F3B23]">Aktifkan Peringatan Sensitif</span>
                            <span class="block text-xs text-[#3E5C42] mt-0.5">Pembeli akan melihat pesan peringatan sebelum membuka kategori ini.</span>
                        </div>
                        <input type="checkbox" name="peringatan_sensitif" value="1"
                               x-model="edit.peringatan_sensitif"
                               class="h-6 w-6 cursor-pointer rounded border-gray-300 text-red-600 focus:ring-red-500">
                    </label>

                    <div x-show="edit.peringatan_sensitif">
                        <label class="block text-sm font-bold text-[#2F5D34] mb-1">Pesan Peringatan (Opsional)</label>
                        <textarea name="pesan_peringatan" rows="2" maxlength="500"
                                  x-model="edit.pesan_peringatan"
                                  placeholder="Kosongkan untuk memakai pesan peringatan bawaan aplikasi."
                                  class="w-full rounded-xl border border-gray-300 bg-white px-3.5 py-2.5 text-sm font-medium text-[#1F3B23] focus:border-red-400 focus:ring-2 focus:ring-red-200"></textarea>
                    </div>
                </div>

                <div class="flex justify-end gap-2 pt-2">
                    <button type="button" @click="closeEdit()" class="min-h-[44px] cursor-pointer rounded-xl bg-gray-100 px-5 py-2.5 text-sm font-bold text-gray-800 hover:bg-gray-200 transition">Batal</button>
                    <button type="submit" :disabled="editTipePenuh"
                            :class="editTipePenuh ? 'opacity-50 cursor-not-allowed' : 'cursor-pointer hover:bg-[#234827]'"
                            class="min-h-[44px] rounded-xl bg-[#2F5D34] px-6 py-2.5 text-sm font-bold text-white transition">Simpan</button>
                </div>
            </form>
        </div>
    </div>

    {{-- Modal Konfirmasi Hapus Kategori --}}
    <div x-cloak x-show="hapusTerbuka" class="fixed inset-0 z-50 flex items-center justify-center p-4" role="dialog" aria-modal="true">
        <div @click="closeHapus()" class="absolute inset-0 bg-[#10260F]/60 backdrop-blur-sm"></div>
        <div class="relative w-full max-w-md rounded-3xl bg-white p-6 shadow-2xl">
            <div class="flex items-start gap-3">
                <div class="grid h-12 w-12 shrink-0 place-items-center rounded-2xl bg-red-100 text-red-700">
                    <span class="material-symbols-outlined text-2xl">delete_forever</span>
                </div>
                <div>
                    <h3 class="text-xl font-extrabold text-[#1F3B23]">Hapus Kategori?</h3>
                    <p class="mt-1 text-sm text-[#3E5C42]">
                        Kamu yakin ingin menghapus kategori <b class="text-[#1F3B23]" x-text="hapusTarget.nama"></b>?
                    </p>
                    <p x-show="hapusTarget.produk > 0" class="mt-2 rounded-xl bg-amber-50 border border-amber-200 px-3 py-2 text-sm font-semibold text-amber-900">
                        Kategori ini masih dipakai oleh <b x-text="hapusTarget.produk"></b> produk aktif. Gunakan tombol Nonaktifkan jika ingin menyembunyikannya.
                    </p>
                </div>
            </div>

            <form :action="'/admin/kategori/' + hapusTarget.id" method="POST" class="mt-6 flex justify-end gap-2">
                @csrf
                @method('DELETE')
                <button type="button" @click="closeHapus()" class="min-h-[44px] cursor-pointer rounded-xl bg-gray-100 px-5 py-2.5 text-sm font-bold text-gray-800 hover:bg-gray-200 transition">
                    Batal
                </button>
                <button type="submit" class="min-h-[44px] cursor-pointer rounded-xl bg-red-600 px-5 py-2.5 text-sm font-bold text-white hover:bg-red-700 transition">
                    Ya, Hapus
                </button>
            </form>
        </div>
    </div>
</div>
@endsection
