@extends('layout.admin')

@section('title', 'Kategori Produk')

@section('content')
@php
    $baris = $kategoris
        ->filter(fn ($k) => in_array($k->tipe, ['dimakan', 'olahan_dapur']) || $k->nama === 'Olahan Dapur')
        ->unique(fn ($k) => mb_strtolower(trim($k->nama)));
    $daftarIkon = ['🥐','🍞','🥪','🥗','🥣','🍎','🍱','🧋','🧃','☕','🍰','🍜','🍛','🍗','🍟','🥟','🧺'];
@endphp
<div class="space-y-6"
     x-data="{
        editTerbuka: false,
        edit: { id: '', nama: '', icon: '', produk: 0, peringatan_sensitif: false, pesan_peringatan: '' },
        openEdit(k) { this.edit = k; this.editTerbuka = true; document.body.classList.add('overflow-hidden'); },
        closeEdit() { this.editTerbuka = false; document.body.classList.remove('overflow-hidden'); }
     }">

    <div>
        <h1 class="text-2xl font-extrabold text-[#2F5D34]">Kategori Produk</h1>
        <p class="text-sm text-[#4E7554] mt-1">Atur kategori produk dan notifikasi peringatan sensitif yang tampil di aplikasi.</p>
    </div>

    @if (session('success'))
        <div class="rounded-xl bg-green-100 px-4 py-3 text-sm font-bold text-green-700">{{ session('success') }}</div>
    @endif
    @if (session('error'))
        <div class="rounded-xl bg-red-100 px-4 py-3 text-sm font-bold text-red-700">{{ session('error') }}</div>
    @endif
    @if ($errors->any())
        <div class="rounded-xl bg-red-100 px-4 py-3 text-sm font-bold text-red-700">{{ $errors->first() }}</div>
    @endif

    {{-- Datalist ikon untuk modal ubah --}}
    <datalist id="daftar-ikon">
        @foreach ($daftarIkon as $e)
            <option value="{{ $e }}">
        @endforeach
    </datalist>

    {{-- Daftar kategori --}}
    <div class="rounded-3xl bg-white shadow-sm overflow-hidden">
        <div class="p-6 border-b border-[#A7C957]/15">
            <h2 class="text-lg font-extrabold text-[#2F5D34]">Daftar Kategori</h2>
            <p class="text-xs text-[#4E7554] mt-1">Kategori produk yang tampil di aplikasi beserta status peringatan konten sensitif.</p>
        </div>
        <div class="overflow-x-auto">
            <table class="w-full min-w-[720px] text-left text-sm">
                <thead class="bg-[#A7C957]/20 text-xs font-bold uppercase tracking-wide text-[#4E7554]">
                    <tr>
                        <th class="px-6 py-4">Nama</th>
                        <th class="px-4 py-4">Tipe</th>
                        <th class="px-4 py-4">Produk</th>
                        <th class="px-4 py-4 text-center">Notifikasi Sensitif</th>
                        <th class="px-4 py-4 text-center">Status</th>
                        <th class="px-4 py-4 text-center">Aksi</th>
                    </tr>
                </thead>
                <tbody>
                    @forelse ($baris as $k)
                        <tr class="border-t border-[#A7C957]/15 hover:bg-[#F8F6F2] transition {{ $k->aktif ? '' : 'opacity-60' }}">
                            <td class="px-6 py-4 font-bold text-[#2F5D34]">
                                <div>{{ $k->icon ? $k->icon . ' ' : '' }}{{ $k->nama }}</div>
                                @if ($k->peringatan_sensitif && $k->pesan_peringatan)
                                    <p class="mt-0.5 text-[11px] font-normal text-[#4E7554] line-clamp-1">
                                        Pesan khusus: {{ $k->pesan_peringatan }}
                                    </p>
                                @endif
                            </td>
                            <td class="px-4 py-4">
                                @if ($k->tipe === 'olahan_dapur')
                                    <span class="rounded-full bg-amber-100 px-3 py-1 text-xs font-bold text-amber-800">Olahan Dapur</span>
                                @else
                                    <span class="rounded-full bg-[#A7C957]/25 px-3 py-1 text-xs font-bold text-[#2F5D34]">Konsumsi Manusia</span>
                                @endif
                            </td>
                            <td class="px-4 py-4">{{ $jumlahProduk[$k->id] ?? 0 }}</td>
                            <td class="px-4 py-4 text-center">
                                <form action="{{ route('admin.kategori.toggleSensitif', $k->id) }}" method="POST" class="inline-flex items-center justify-center">
                                    @csrf
                                    <button type="submit"
                                            title="Klik untuk nyalakan/matikan Notifikasi Sensitif"
                                            class="inline-flex items-center gap-2 rounded-full px-3 py-1 text-xs font-bold transition {{ $k->peringatan_sensitif ? 'bg-red-100 text-red-700 hover:bg-red-200' : 'bg-gray-100 text-gray-600 hover:bg-gray-200' }}">
                                        <span class="relative inline-flex h-4 w-7 items-center rounded-full transition {{ $k->peringatan_sensitif ? 'bg-red-600' : 'bg-gray-400' }}">
                                            <span class="inline-block h-3 w-3 transform rounded-full bg-white transition {{ $k->peringatan_sensitif ? 'translate-x-3.5' : 'translate-x-0.5' }}"></span>
                                        </span>
                                        {{ $k->peringatan_sensitif ? 'Aktif' : 'Nonaktif' }}
                                    </button>
                                </form>
                            </td>
                            <td class="px-4 py-4 text-center">
                                @if ($k->aktif)
                                    <span class="rounded-full bg-green-100 px-3 py-1 text-xs font-bold text-green-700">Aktif</span>
                                @else
                                    <span class="rounded-full bg-gray-100 px-3 py-1 text-xs font-bold text-gray-600">Nonaktif</span>
                                @endif
                            </td>
                            <td class="px-4 py-4">
                                <div class="flex items-center justify-center gap-2">
                                    <button type="button"
                                            @click="openEdit(@js([
                                                'id' => $k->id,
                                                'nama' => $k->nama,
                                                'icon' => $k->icon ?? '',
                                                'produk' => $jumlahProduk[$k->id] ?? 0,
                                                'peringatan_sensitif' => (bool) $k->peringatan_sensitif,
                                                'pesan_peringatan' => $k->pesan_peringatan ?? '',
                                            ]))"
                                            class="inline-flex items-center gap-1 rounded-lg bg-[#A7C957]/30 px-3 py-1.5 text-xs font-bold text-[#2F5D34] hover:bg-[#A7C957]/50 transition">
                                        <span class="material-symbols-outlined text-[16px]">edit</span> Ubah
                                    </button>
                                    <form action="{{ route('admin.kategori.toggle', $k->id) }}" method="POST">
                                        @csrf
                                        <button type="submit"
                                                class="inline-flex items-center gap-1 rounded-lg px-3 py-1.5 text-xs font-bold transition {{ $k->aktif ? 'bg-red-100 text-red-700 hover:bg-red-200' : 'bg-green-100 text-green-700 hover:bg-green-200' }}">
                                            {{ $k->aktif ? 'Nonaktifkan' : 'Aktifkan' }}
                                        </button>
                                    </form>
                                </div>
                            </td>
                        </tr>
                    @empty
                        <tr><td colspan="6" class="px-6 py-8 text-center text-[#4E7554]">Belum ada kategori.</td></tr>
                    @endforelse
                </tbody>
            </table>
        </div>
    </div>

    {{-- Modal ubah --}}
    <div x-cloak x-show="editTerbuka" class="fixed inset-0 z-50 flex items-center justify-center p-4" role="dialog" aria-modal="true">
        <div @click="closeEdit()" class="absolute inset-0 bg-[#10260F]/60 backdrop-blur-sm"></div>
        <div class="relative w-full max-w-md rounded-3xl bg-white p-6 shadow-2xl">
            <div class="flex items-start justify-between mb-4">
                <h3 class="text-lg font-extrabold text-[#2F5D34]">Ubah kategori</h3>
                <button type="button" @click="closeEdit()" class="text-gray-400 hover:text-gray-600"><span class="material-symbols-outlined">close</span></button>
            </div>
            <form :action="'/admin/kategori/' + edit.id" method="POST" class="space-y-4">
                @csrf
                @method('PUT')
                <div>
                    <label class="block text-xs font-bold text-[#4E7554] mb-1">Nama kategori</label>
                    <input type="text" name="nama" required maxlength="100" x-model="edit.nama"
                           class="w-full rounded-xl border border-gray-200 bg-[#F8F6F2] px-3 py-2.5 text-sm font-semibold focus:border-[#A7C957] focus:ring-2 focus:ring-[#A7C957]/20">
                    <p class="mt-1 text-xs text-[#4E7554]" x-show="edit.produk > 0">
                        Mengubah nama ikut memperbarui <b x-text="edit.produk"></b> produk yang memakai kategori ini.
                    </p>
                </div>
                <div>
                    <label class="block text-xs font-bold text-[#4E7554] mb-1">Ikon (emoji)</label>
                    <input type="text" name="icon" maxlength="16" list="daftar-ikon" x-model="edit.icon"
                           class="w-full rounded-xl border border-gray-200 bg-[#F8F6F2] px-3 py-2.5 text-sm font-semibold focus:border-[#A7C957] focus:ring-2 focus:ring-[#A7C957]/20">
                </div>

                {{-- Toggle Notifikasi Sensitif --}}
                <div class="rounded-2xl border border-red-100 bg-red-50/60 p-3.5 space-y-3">
                    <label class="flex items-center justify-between gap-3 cursor-pointer">
                        <div>
                            <span class="block text-xs font-extrabold text-[#2F5D34]">Aktifkan Notifikasi Sensitif</span>
                            <span class="block text-[11px] text-[#4E7554]">Tampilkan dialog peringatan sebelum pelanggan melihat kategori ini.</span>
                        </div>
                        <input type="checkbox" name="peringatan_sensitif" value="1"
                               x-model="edit.peringatan_sensitif"
                               class="h-5 w-5 rounded border-gray-300 text-red-600 focus:ring-red-500">
                    </label>

                    <div x-show="edit.peringatan_sensitif">
                        <label class="block text-xs font-bold text-[#4E7554] mb-1">Pesan peringatan (opsional)</label>
                        <textarea name="pesan_peringatan" rows="2" maxlength="500"
                                  x-model="edit.pesan_peringatan"
                                  placeholder="Kosongkan untuk memakai pesan peringatan default aplikasi."
                                  class="w-full rounded-xl border border-gray-200 bg-white px-3 py-2 text-xs font-semibold focus:border-red-400 focus:ring-2 focus:ring-red-200"></textarea>
                    </div>
                </div>

                <div class="flex justify-end gap-2 pt-2">
                    <button type="button" @click="closeEdit()" class="rounded-xl bg-gray-100 px-4 py-2 text-sm font-bold text-gray-700 hover:bg-gray-200">Batal</button>
                    <button type="submit" class="rounded-xl bg-[#2F5D34] px-5 py-2 text-sm font-bold text-white hover:bg-[#235139]">Simpan</button>
                </div>
            </form>
        </div>
    </div>
</div>
@endsection
