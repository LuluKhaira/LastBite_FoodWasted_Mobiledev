@php
    $pendingVerifCount = \App\Models\Mitra::whereIn('status_verifikasi', ['menunggu_verifikasi', 'pending'])
        ->whereNotNull('foto_ktp')
        ->count();
    $adminNamaPengguna = session('admin_nama_pengguna', 'Admin LastBite');
    $adminInitials = strtoupper(substr(preg_replace('/[^A-Za-z]/', '', $adminNamaPengguna) ?: 'AL', 0, 2));
@endphp
<header class="sticky top-0 z-20 h-20 flex items-center justify-between gap-4 px-6 bg-white/70 backdrop-blur border-b border-[#A7C957]/30">
    {{-- Pencarian --}}
    <form action="{{ route('admin.mitra') }}" method="GET" class="relative w-full max-w-xl">
        <span class="material-symbols-outlined absolute left-4 top-1/2 -translate-y-1/2 text-[#4E7554]">search</span>
        <input type="text" name="q" value="{{ request('q') }}" placeholder="Cari mitra atau produk..."
               class="w-full h-12 pl-12 pr-4 rounded-full bg-[#A7C957]/20 text-sm placeholder-[#4E7554]/70 border-0 focus:ring-2 focus:ring-[#A7C957] outline-none">
    </form>

    {{-- Notifikasi & profil --}}
    <div class="flex items-center gap-4" x-data="{ openNotif: false, openProfile: false }">
        <div class="relative">
            <button type="button" @click="openNotif = !openNotif; openProfile = false" class="relative text-[#2F5D34] p-1.5 rounded-full hover:bg-[#A7C957]/20 transition cursor-pointer" title="Notifikasi">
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

        <span class="h-8 w-px bg-[#A7C957]/40"></span>

        <div class="relative">
            <button type="button" @click="openProfile = !openProfile; openNotif = false" class="flex items-center gap-2 rounded-full hover:bg-[#A7C957]/15 pr-2 py-1 transition cursor-pointer">
                <span class="w-10 h-10 rounded-full bg-[#A7C957] text-[#2F5D34] grid place-items-center text-sm font-bold">{{ $adminInitials }}</span>
                <span class="hidden md:inline text-sm font-bold text-[#2F5D34]">{{ $adminNamaPengguna }}</span>
                <span class="material-symbols-outlined text-[#4E7554] text-[18px]">expand_more</span>
            </button>

            <div x-cloak x-show="openProfile" @click.outside="openProfile = false" x-transition
                 class="absolute right-0 mt-2 w-52 rounded-2xl bg-white border border-gray-200 shadow-lg py-2 z-50">
                <div class="px-4 py-2.5 border-b border-gray-100">
                    <p class="text-xs text-[#4E7554]">Masuk sebagai</p>
                    <p class="text-sm font-bold text-[#10260F] truncate">{{ $adminNamaPengguna }}</p>
                </div>
                <form action="{{ route('admin.logout') }}" method="POST" class="mt-1 px-2">
                    @csrf
                    <button type="submit" class="w-full flex items-center gap-2 px-3 py-2 rounded-xl text-sm font-semibold text-red-600 hover:bg-red-50 transition cursor-pointer">
                        <span class="material-symbols-outlined text-[18px]">logout</span>
                        Keluar
                    </button>
                </form>
            </div>
        </div>
    </div>
</header>
