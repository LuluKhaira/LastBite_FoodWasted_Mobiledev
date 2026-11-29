@extends('layout.admin')

@section('title', 'Verifikasi Mitra')

@section('content')
{{-- Inisialisasi Alpine.js untuk state modal --}}
<div class="space-y-6" x-data="{ 
    showModal: false, 
    selectedMitra: null,
    openModal(mitra) {
        this.selectedMitra = mitra;
        this.showModal = true;
        document.body.classList.add('overflow-hidden');
    },
    closeModal() {
        this.showModal = false;
        this.selectedMitra = null;
        document.body.classList.remove('overflow-hidden');
    }
}">

    <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
            <h1 class="text-2xl font-extrabold text-[#2F5D34]">Verifikasi Mitra</h1>
            <p class="text-sm text-[#4E7554] mt-1">Tinjau dan setujui pendaftaran mitra baru LastBite.</p>
        </div>

        {{-- Tab Status Verifikasi --}}
        <div class="flex flex-wrap gap-2">
            <a href="{{ route('admin.verifikasi', ['status' => 'menunggu_verifikasi']) }}"
               class="rounded-full px-4 py-2 text-xs font-bold transition {{ $status === 'menunggu_verifikasi' ? 'bg-[#A7C957] text-[#2F5D34] shadow-sm' : 'bg-[#A7C957]/20 text-[#2F5D34] hover:bg-[#A7C957]/40' }}">
                Menunggu ({{ $counts['menunggu'] }})
            </a>
            <a href="{{ route('admin.verifikasi', ['status' => 'disetujui']) }}"
               class="rounded-full px-4 py-2 text-xs font-bold transition {{ $status === 'disetujui' ? 'bg-[#A7C957] text-[#2F5D34] shadow-sm' : 'bg-[#A7C957]/20 text-[#2F5D34] hover:bg-[#A7C957]/40' }}">
                Disetujui ({{ $counts['disetujui'] }})
            </a>
            <a href="{{ route('admin.verifikasi', ['status' => 'ditolak']) }}"
               class="rounded-full px-4 py-2 text-xs font-bold transition {{ $status === 'ditolak' ? 'bg-[#A7C957] text-[#2F5D34] shadow-sm' : 'bg-[#A7C957]/20 text-[#2F5D34] hover:bg-[#A7C957]/40' }}">
                Ditolak ({{ $counts['ditolak'] }})
            </a>
            <a href="{{ route('admin.verifikasi', ['status' => 'semua']) }}"
               class="rounded-full px-4 py-2 text-xs font-bold transition {{ $status === 'semua' ? 'bg-[#A7C957] text-[#2F5D34] shadow-sm' : 'bg-[#A7C957]/20 text-[#2F5D34] hover:bg-[#A7C957]/40' }}">
                Semua ({{ $counts['semua'] }})
            </a>
        </div>
    </div>

    @if(session('status'))
        <div class="rounded-2xl bg-[#A7C957]/30 p-4 text-sm font-bold text-[#2F5D34] flex items-center gap-2">
            <span class="material-symbols-outlined text-[20px]">check_circle</span>
            {{ session('status') }}
        </div>
    @endif

    <div class="rounded-3xl bg-white shadow-sm overflow-hidden">
        <div class="overflow-x-auto">
            <table class="w-full min-w-[850px] text-left text-sm">
                <thead class="bg-[#A7C957]/20 text-xs font-bold uppercase tracking-wide text-[#4E7554]">
                    <tr>
                        <th class="px-6 py-4">Nama Usaha / Mitra</th>
                        <th class="px-4 py-4">Kontak WA</th>
                        <th class="px-4 py-4">Dokumen Legalitas</th>
                        <th class="px-4 py-4">Status</th>
                        <th class="px-4 py-4">Waktu Pengajuan</th>
                        <th class="px-4 py-4 text-center">Aksi</th>
                    </tr>
                </thead>
                <tbody>
                    @forelse($pendingMitras as $mitra)
                        @php
                            $tgl = ($mitra->updated_at ?? $mitra->created_at)->timezone('Asia/Jakarta');
                            $ktpExt = strtolower(pathinfo($mitra->foto_ktp ?? '', PATHINFO_EXTENSION));
                            $npwpExt = strtolower(pathinfo($mitra->foto_npwp ?? '', PATHINFO_EXTENSION));
                            $halalExt = strtolower(pathinfo($mitra->sertifikat_halal ?? '', PATHINFO_EXTENSION));

                            $stLabel = match($mitra->status_verifikasi) {
                                'disetujui', 'approved' => 'Disetujui',
                                'ditolak' => 'Ditolak',
                                default => 'Menunggu Verifikasi',
                            };
                            $stClass = match($mitra->status_verifikasi) {
                                'disetujui', 'approved' => 'bg-green-100 text-green-700',
                                'ditolak' => 'bg-red-100 text-red-700',
                                default => 'bg-amber-100 text-amber-800',
                            };
                        @endphp
                        <tr class="border-t border-[#A7C957]/15 hover:bg-[#F8F6F2] transition">
                            <td class="px-6 py-4">
                                <p class="font-extrabold text-[#2F5D34]">{{ $mitra->nama_usaha ?: 'Tanpa Nama' }}</p>
                                <p class="text-xs text-[#4E7554]">{{ $mitra->alamat ?? 'Alamat belum diisi' }}</p>
                            </td>
                            <td class="px-4 py-4 font-semibold">{{ $mitra->no_whatsapp }}</td>
                            <td class="px-4 py-4">
                                <div class="flex flex-wrap gap-1">
                                    @if($mitra->foto_ktp) <span class="rounded bg-[#A7C957]/30 px-2 py-1 text-[10px] font-bold">KTP</span> @endif
                                    @if($mitra->foto_npwp) <span class="rounded bg-[#A7C957]/30 px-2 py-1 text-[10px] font-bold">NPWP</span> @endif
                                    @if($mitra->sertifikat_halal) <span class="rounded bg-[#A7C957]/30 px-2 py-1 text-[10px] font-bold">Halal</span> @endif
                                </div>
                            </td>
                            <td class="px-4 py-4">
                                <span class="rounded-full px-2.5 py-1 text-[11px] font-bold {{ $stClass }}">
                                    {{ $stLabel }}
                                </span>
                            </td>
                            <td class="px-4 py-4">
                                <p class="font-bold text-xs text-[#2F5D34]">{{ $tgl->locale('id')->translatedFormat('d M Y, H:i') }} WIB</p>
                                <p class="text-[11px] text-[#4E7554]">{{ $tgl->locale('id')->diffForHumans() }}</p>
                            </td>
                            <td class="px-4 py-4 text-center">
                                {{-- Tombol untuk memicu Modal --}}
                                <button @click="openModal({
                                    id: {{ $mitra->id_mitra }},
                                    nama: '{{ addslashes($mitra->nama_usaha ?: 'Tanpa Nama') }}',
                                    alamat: '{{ addslashes($mitra->alamat ?? 'Alamat belum diisi') }}',
                                    wa: '{{ $mitra->no_whatsapp }}',
                                    status: '{{ $mitra->status_verifikasi }}',
                                    statusLabel: '{{ $stLabel }}',
                                    statusClass: '{{ $stClass }}',
                                    alasan: '{{ addslashes($mitra->alasan_penolakan ?? '') }}',
                                    tanggal: '{{ $tgl->locale('id')->translatedFormat('d F Y, H:i') }} WIB',
                                    ktp: '{{ $mitra->foto_ktp ? asset('storage/' . $mitra->foto_ktp) : null }}',
                                    ktp_url: '{{ $mitra->foto_ktp ? route('admin.mitra.dokumen', ['id' => $mitra->id_mitra, 'field' => 'foto_ktp']) : null }}',
                                    ktp_ext: '{{ $ktpExt }}',
                                    npwp: '{{ $mitra->foto_npwp ? asset('storage/' . $mitra->foto_npwp) : null }}',
                                    npwp_url: '{{ $mitra->foto_npwp ? route('admin.mitra.dokumen', ['id' => $mitra->id_mitra, 'field' => 'foto_npwp']) : null }}',
                                    npwp_ext: '{{ $npwpExt }}',
                                    halal: '{{ $mitra->sertifikat_halal ? asset('storage/' . $mitra->sertifikat_halal) : null }}',
                                    halal_url: '{{ $mitra->sertifikat_halal ? route('admin.mitra.dokumen', ['id' => $mitra->id_mitra, 'field' => 'sertifikat_halal']) : null }}',
                                    halal_ext: '{{ $halalExt }}'
                                })"
                                   class="inline-flex items-center gap-1 rounded-lg bg-[#2F5D34] px-3 py-1.5 text-xs font-bold text-white hover:bg-[#235139] transition">
                                    <span class="material-symbols-outlined text-[16px]">visibility</span> Tinjau
                                </button>
                            </td>
                        </tr>
                    @empty
                        <tr><td colspan="6" class="px-6 py-10 text-center text-[#4E7554]">Tidak ada data mitra pada filter ini.</td></tr>
                    @endforelse
                </tbody>
            </table>
        </div>
    </div>

    {{-- ================= MODAL POPUP DETAIL ================= --}}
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
             class="relative w-full max-w-3xl max-h-[90vh] flex flex-col overflow-hidden rounded-3xl bg-white shadow-2xl">
            
            {{-- Header Modal --}}
            <div class="flex items-start justify-between border-b border-gray-100 p-6">
                <div class="flex gap-4">
                    <div class="grid h-12 w-12 shrink-0 place-items-center rounded-full bg-[#A7C957]/30 text-[#2F5D34]">
                        <span class="material-symbols-outlined text-2xl">storefront</span>
                    </div>
                    <div>
                        <div class="flex items-center gap-2">
                            <h3 class="text-xl font-extrabold text-[#2F5D34]" x-text="selectedMitra?.nama"></h3>
                            <span class="rounded-full px-2.5 py-0.5 text-[11px] font-bold" :class="selectedMitra?.statusClass" x-text="selectedMitra?.statusLabel"></span>
                        </div>
                        <p class="text-sm text-[#4E7554]" x-text="selectedMitra?.alamat"></p>
                    </div>
                </div>
                <button @click="closeModal()" class="text-gray-400 hover:text-gray-600 transition">
                    <span class="material-symbols-outlined">close</span>
                </button>
            </div>

            {{-- Body Modal (Scrollable) --}}
            <div class="overflow-y-auto p-6 space-y-6">
                
                {{-- Banner Status --}}
                <div class="flex items-center gap-2 rounded-xl bg-[#A7C957]/15 p-3 text-sm font-semibold text-[#2F5D34]">
                    <span class="material-symbols-outlined">verified_user</span> Pemeriksaan Berkas Kelayakan & Kepatuhan Pangan LastBite
                </div>

                {{-- Grid Informasi --}}
                <div class="grid grid-cols-1 md:grid-cols-2 gap-4 rounded-xl border border-gray-100 p-4 text-sm">
                    <div>
                        <p class="text-xs font-bold text-[#4E7554] mb-1">Kontak WhatsApp</p>
                        <p class="font-semibold" x-text="selectedMitra?.wa"></p>
                    </div>
                    <div>
                        <p class="text-xs font-bold text-[#4E7554] mb-1">Tanggal Pengajuan</p>
                        <p class="font-semibold" x-text="selectedMitra?.tanggal"></p>
                    </div>
                    <div>
                        <p class="text-xs font-bold text-[#4E7554] mb-1">Alamat Fisik Outlet</p>
                        <p class="font-semibold" x-text="selectedMitra?.alamat"></p>
                    </div>
                    <div>
                        <p class="text-xs font-bold text-[#4E7554] mb-1">Status Verifikasi</p>
                        <p class="font-semibold" :class="selectedMitra?.statusClass" x-text="selectedMitra?.statusLabel"></p>
                    </div>
                </div>

                {{-- Dokumen & Foto Bukti Fisik --}}
                <div>
                    <div class="flex items-center justify-between mb-3">
                        <h4 class="text-sm font-extrabold text-[#2F5D34]">Dokumen & Foto Bukti Fisik</h4>
                        <span class="text-xs font-bold text-[#4E7554]">Klik dokumen untuk memperbesar</span>
                    </div>
                    <div class="grid grid-cols-1 sm:grid-cols-3 gap-3">
                        
                        {{-- Foto KTP --}}
                        <div class="rounded-xl border border-gray-200 overflow-hidden bg-white shadow-sm flex flex-col justify-between">
                            <template x-if="selectedMitra?.ktp">
                                <div>
                                    <template x-if="selectedMitra.ktp_ext === 'pdf'">
                                        <div class="w-full h-32 bg-red-50 flex flex-col items-center justify-center p-3 text-center">
                                            <span class="material-symbols-outlined text-red-600 text-3xl mb-1">picture_as_pdf</span>
                                            <span class="text-xs font-bold text-red-700">Dokumen PDF</span>
                                        </div>
                                    </template>
                                    <template x-if="selectedMitra.ktp_ext === 'heic' || selectedMitra.ktp_ext === 'heif'">
                                        <div class="w-full h-32 bg-amber-50 flex flex-col items-center justify-center p-3 text-center">
                                            <span class="material-symbols-outlined text-amber-600 text-3xl mb-1">photo</span>
                                            <span class="text-xs font-bold text-amber-800">Format Gambar HEIC</span>
                                        </div>
                                    </template>
                                    <template x-if="selectedMitra.ktp_ext !== 'pdf' && selectedMitra.ktp_ext !== 'heic' && selectedMitra.ktp_ext !== 'heif'">
                                        <a :href="selectedMitra.ktp_url || selectedMitra.ktp" target="_blank" title="Klik untuk melihat foto KTP">
                                            <img :src="selectedMitra.ktp" class="w-full h-32 object-cover transition hover:opacity-90" alt="KTP"
                                                 x-on:error="$event.target.style.display='none'; $event.target.nextElementSibling.style.display='flex'">
                                            <div style="display:none" class="w-full h-32 bg-gray-50 flex-col items-center justify-center text-center p-2">
                                                <span class="material-symbols-outlined text-gray-400 mb-1">description</span>
                                                <span class="text-xs font-bold text-[#2F5D34]">KTP Terlampir</span>
                                            </div>
                                        </a>
                                    </template>
                                </div>
                            </template>
                            <template x-if="!selectedMitra?.ktp">
                                <div class="w-full h-32 bg-gray-50 flex items-center justify-center text-xs text-gray-400">Tidak ada foto KTP</div>
                            </template>
                            <div class="p-2 bg-white border-t border-gray-100 flex items-center justify-between px-3">
                                <p class="text-[11px] font-bold text-[#2F5D34]">KTP Pemilik Usaha</p>
                                <template x-if="selectedMitra?.ktp_url">
                                    <a :href="selectedMitra.ktp_url" target="_blank" class="text-[11px] font-extrabold text-blue-600 hover:underline">Buka</a>
                                </template>
                            </div>
                        </div>

                        {{-- Foto NPWP --}}
                        <div class="rounded-xl border border-gray-200 overflow-hidden bg-white shadow-sm flex flex-col justify-between">
                            <template x-if="selectedMitra?.npwp">
                                <div>
                                    <template x-if="selectedMitra.npwp_ext === 'pdf'">
                                        <div class="w-full h-32 bg-red-50 flex flex-col items-center justify-center p-3 text-center">
                                            <span class="material-symbols-outlined text-red-600 text-3xl mb-1">picture_as_pdf</span>
                                            <span class="text-xs font-bold text-red-700">Dokumen PDF</span>
                                        </div>
                                    </template>
                                    <template x-if="selectedMitra.npwp_ext === 'heic' || selectedMitra.npwp_ext === 'heif'">
                                        <div class="w-full h-32 bg-amber-50 flex flex-col items-center justify-center p-3 text-center">
                                            <span class="material-symbols-outlined text-amber-600 text-3xl mb-1">photo</span>
                                            <span class="text-xs font-bold text-amber-800">Format Gambar HEIC</span>
                                        </div>
                                    </template>
                                    <template x-if="selectedMitra.npwp_ext !== 'pdf' && selectedMitra.npwp_ext !== 'heic' && selectedMitra.npwp_ext !== 'heif'">
                                        <a :href="selectedMitra.npwp_url || selectedMitra.npwp" target="_blank" title="Klik untuk melihat foto NPWP">
                                            <img :src="selectedMitra.npwp" class="w-full h-32 object-cover transition hover:opacity-90" alt="NPWP"
                                                 x-on:error="$event.target.style.display='none'; $event.target.nextElementSibling.style.display='flex'">
                                            <div style="display:none" class="w-full h-32 bg-gray-50 flex-col items-center justify-center text-center p-2">
                                                <span class="material-symbols-outlined text-gray-400 mb-1">description</span>
                                                <span class="text-xs font-bold text-[#2F5D34]">NPWP Terlampir</span>
                                            </div>
                                        </a>
                                    </template>
                                </div>
                            </template>
                            <template x-if="!selectedMitra?.npwp">
                                <div class="w-full h-32 bg-gray-50 flex items-center justify-center text-xs text-gray-400">Tidak ada foto NPWP</div>
                            </template>
                            <div class="p-2 bg-white border-t border-gray-100 flex items-center justify-between px-3">
                                <p class="text-[11px] font-bold text-[#2F5D34]">NPWP / Legalitas</p>
                                <template x-if="selectedMitra?.npwp_url">
                                    <a :href="selectedMitra.npwp_url" target="_blank" class="text-[11px] font-extrabold text-blue-600 hover:underline">Buka</a>
                                </template>
                            </div>
                        </div>

                        {{-- Sertifikat Halal --}}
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
                                        <a :href="selectedMitra.halal_url || selectedMitra.halal" target="_blank" title="Klik untuk melihat foto Sertifikat Halal">
                                            <img :src="selectedMitra.halal" class="w-full h-32 object-cover transition hover:opacity-90" alt="Halal"
                                                 x-on:error="$event.target.style.display='none'; $event.target.nextElementSibling.style.display='flex'">
                                            <div style="display:none" class="w-full h-32 bg-gray-50 flex-col items-center justify-center text-center p-2">
                                                <span class="material-symbols-outlined text-gray-400 mb-1">verified</span>
                                                <span class="text-xs font-bold text-[#2F5D34]">Sertifikat Halal</span>
                                            </div>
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

                {{-- Status Penolakan jika sudah pernah ditolak --}}
                <template x-if="selectedMitra?.status === 'ditolak'">
                    <div class="rounded-2xl bg-red-50 border border-red-200 p-4 text-sm text-red-700">
                        <p class="font-bold flex items-center gap-1.5 mb-1">
                            <span class="material-symbols-outlined text-lg">info</span> Alasan Penolakan:
                        </p>
                        <p class="text-xs text-red-600" x-text="selectedMitra.alasan || 'Tidak ada catatan alasan.'"></p>
                    </div>
                </template>
            </div>

            {{-- Footer Modal (Aksi) --}}
            <div class="border-t border-gray-100 p-4 bg-[#F8F6F2] flex items-center justify-between gap-3 rounded-b-3xl">
                
                {{-- Jika Status Disetujui --}}
                <template x-if="selectedMitra?.status === 'disetujui' || selectedMitra?.status === 'approved'">
                    <div class="w-full flex items-center justify-between">
                        <div class="flex items-center gap-2 text-green-700 font-extrabold text-sm">
                            <span class="material-symbols-outlined">check_circle</span> Mitra ini telah disetujui
                        </div>
                        <form :action="'/admin/mitra/' + selectedMitra?.id + '/tolak'" method="POST" class="flex gap-2">
                            @csrf
                            <input type="hidden" name="alasan" value="Dibatalkan oleh Admin.">
                            <button type="submit" onclick="return confirm('Apakah Anda yakin ingin mencabut persetujuan mitra ini?')" 
                                    class="rounded-xl border border-red-200 bg-white px-4 py-2 text-xs font-bold text-red-600 hover:bg-red-50 transition">
                                Cabut Persetujuan
                            </button>
                        </form>
                    </div>
                </template>

                {{-- Jika Status Ditolak --}}
                <template x-if="selectedMitra?.status === 'ditolak'">
                    <div class="w-full flex items-center justify-between">
                        <div class="flex items-center gap-2 text-red-700 font-extrabold text-sm">
                            <span class="material-symbols-outlined">cancel</span> Mitra ini berstatus Ditolak
                        </div>
                        <form :action="'/admin/mitra/' + selectedMitra?.id + '/setujui'" method="POST">
                            @csrf
                            <button type="submit" class="flex items-center gap-1 rounded-xl bg-[#2F5D34] px-5 py-2 text-xs font-bold text-white hover:bg-[#235139] transition">
                                <span class="material-symbols-outlined text-[16px]">check_circle</span> Setujui Ulang Mitra Ini
                            </button>
                        </form>
                    </div>
                </template>

                {{-- Jika Status Menunggu Verifikasi / Pending --}}
                <template x-if="selectedMitra?.status !== 'disetujui' && selectedMitra?.status !== 'approved' && selectedMitra?.status !== 'ditolak'">
                    <div class="w-full flex items-center justify-between gap-3">
                        {{-- Tombol Tolak --}}
                        <form :action="'/admin/mitra/' + selectedMitra?.id + '/tolak'" method="POST" class="flex-1 flex gap-2">
                            @csrf
                            <input type="text" name="alasan" required placeholder="Alasan Penolakan..." class="w-full rounded-xl border border-gray-200 px-3 py-2 text-sm focus:border-red-400 outline-none">
                            <button type="submit" class="flex items-center gap-1 rounded-xl bg-red-100 px-4 py-2 text-sm font-bold text-red-700 hover:bg-red-200 transition">
                                <span class="material-symbols-outlined text-[18px]">cancel</span> Tolak
                            </button>
                        </form>

                        {{-- Tombol Setujui --}}
                        <form :action="'/admin/mitra/' + selectedMitra?.id + '/setujui'" method="POST" class="shrink-0">
                            @csrf
                            <button type="submit" class="flex items-center gap-1 rounded-xl bg-[#2F5D34] px-6 py-2 text-sm font-bold text-white hover:bg-[#235139] transition">
                                <span class="material-symbols-outlined text-[18px]">check_circle</span> Setujui Mitra Ini
                            </button>
                        </form>
                    </div>
                </template>
            </div>
            
        </div>
    </div>

</div>
@endsection
