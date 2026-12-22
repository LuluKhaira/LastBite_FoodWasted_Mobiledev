@php
    $pendingVerifCount = \App\Models\Mitra::whereIn('status_verifikasi', ['menunggu_verifikasi', 'pending'])
        ->whereNotNull('foto_ktp')
        ->count();
@endphp
<header class="sticky top-0 z-20 h-20 flex items-center justify-end gap-4 px-6 bg-white/70 backdrop-blur border-b border-[#A7C957]/30">
    {{-- Notifikasi --}}
    <div class="flex items-center gap-4" x-data="{ openNotif: false }">
        <div class="relative">
            <button type="button" @click="openNotif = !openNotif" class="relative text-[#2F5D34] p-1.5 rounded-full hover:bg-[#A7C957]/20 transition cursor-pointer" title="Notifikasi">
                <span class="material-symbols-outlined">notifications</span>
                @if($pendingVerifCount > 0)
                    <span class="absolute top-0.5 right-0.5 min-w-[16px] h-4 px-1 rounded-full bg-red-600 text-white text-[10px] font-bold flex items-center justify-center">
                        {{ $pendingVerifCount > 9 ? '9+' : $pendingVerifCount }}
                    </span>
                @endif
            </button>

            <div x-cloak x-show="openNotif" @click.outside="openNotif = false" x-transition
                 class="absolute right-0 mt-2 w-72 rounded-2xl bg-white border border-gray-200 shadow-lg py-2 z-50">
                <div class="px-4 py-2 border-b border-gray-100">
                    <p class="text-xs font-bold uppercase tracking-wide text-[#4E7554]">Notifikasi Admin</p>
                </div>
                @if($pendingVerifCount > 0)
                    <a href="{{ route('admin.verifikasi') }}" class="flex items-start gap-3 px-4 py-3 hover:bg-[#F8F6F2] transition">
                        <span class="material-symbols-outlined text-amber-600 mt-0.5">verified_user</span>
                        <div class="text-xs">
                            <p class="font-bold text-[#10260F]">{{ $pendingVerifCount }} Mitra Menunggu Verifikasi</p>
                            <p class="text-[#4E7554] mt-0.5">Klik untuk meninjau dokumen KTP & usaha.</p>
                        </div>
                    </a>
                @else
                    <div class="px-4 py-4 text-xs text-center text-[#4E7554]">
                        Semua antrean verifikasi sudah ditinjau.
                    </div>
                @endif
            </div>
        </div>
    </div>
</header>