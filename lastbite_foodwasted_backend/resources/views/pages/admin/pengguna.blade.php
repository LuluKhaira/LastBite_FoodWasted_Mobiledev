@extends('layout.admin')

@section('title', 'Data Pengguna')

@section('content')
<div class="space-y-6">
    <div>
        <h1 class="text-2xl font-extrabold text-[#2F5D34]">Data Pengguna</h1>
        <p class="text-sm text-[#4E7554] mt-1">Daftar pengguna aplikasi LastBite (Pembeli).</p>
    </div>

    <div class="rounded-3xl bg-white shadow-sm overflow-hidden">
        <div class="overflow-x-auto">
            <table class="w-full min-w-[700px] text-left text-sm">
                <thead class="bg-[#A7C957]/20 text-xs font-bold uppercase tracking-wide text-[#4E7554]">
                    <tr>
                        <th class="px-6 py-4">Nama</th>
                        <th class="px-4 py-4">Nama Pengguna</th>
                        <th class="px-4 py-4">No. HP</th>
                        <th class="px-4 py-4">Bergabung</th>
                        <th class="px-4 py-4 text-center">Peringatan</th>
                        <th class="px-4 py-4 text-center">Status</th>
                    </tr>
                </thead>
                <tbody>
                    @forelse($users as $user)
                        @php
                            $peringatan = (int) ($user->jumlah_peringatan ?? 0);
                            $batas = (int) ($batasPeringatan ?? 3);
                            $diblokir = $user->diblokir_sampai && \Carbon\Carbon::parse($user->diblokir_sampai)->greaterThan(now());
                            $sampaiTeks = $diblokir
                                ? \App\Services\ModerasiService::formatTanggalJam(\Carbon\Carbon::parse($user->diblokir_sampai))
                                : null;
                        @endphp
                        <tr class="border-t border-[#A7C957]/15 hover:bg-[#F8F6F2] transition">
                            <td class="px-6 py-4">
                                <div class="flex items-center gap-3">
                                    @php $fotoUserUrl = $user->fotoProfilUrl(); @endphp
                                    @if($fotoUserUrl)
                                        <img src="{{ $fotoUserUrl }}" alt="{{ $user->name }}"
                                             class="h-10 w-10 shrink-0 rounded-full object-cover border border-[#A7C957]/40 bg-[#A7C957]/20">
                                    @else
                                        <div class="grid h-10 w-10 shrink-0 place-items-center rounded-full bg-[#A7C957]/40 text-[#2F5D34]">
                                            <span class="material-symbols-outlined">person</span>
                                        </div>
                                    @endif
                                    <p class="font-bold text-[#2F5D34]">{{ $user->name }}</p>
                                </div>
                            </td>
                            <td class="px-4 py-4 font-medium text-[#4E7554]">{{ $user->nama_pengguna ? '@' . $user->nama_pengguna : ($user->email ?? '-') }}</td>
                            <td class="px-4 py-4 font-semibold">{{ $user->no_hp ?? '-' }}</td>
                            <td class="px-4 py-4 text-xs text-[#4E7554]">{{ $user->created_at->format('d M Y') }}</td>
                            <td class="px-4 py-4 text-center">
                                <span class="inline-flex items-center rounded-full px-2.5 py-1 text-xs font-bold {{ $peringatan > 0 ? 'bg-amber-100 text-amber-800' : 'bg-gray-100 text-gray-600' }}">
                                    {{ $peringatan }} dari {{ $batas }}
                                </span>
                            </td>
                            <td class="px-4 py-4 text-center">
                                @if($diblokir)
                                    <div class="inline-flex flex-col items-center gap-0.5">
                                        <span class="inline-flex items-center rounded-full bg-red-100 px-2.5 py-1 text-xs font-bold text-red-700">
                                            Diblokir
                                        </span>
                                        <span class="text-[11px] font-semibold text-red-600">Sampai {{ $sampaiTeks }}</span>
                                    </div>
                                @else
                                    <span class="inline-flex items-center rounded-full bg-green-100 px-2.5 py-1 text-xs font-bold text-green-700">
                                        Aktif
                                    </span>
                                @endif
                            </td>
                        </tr>
                    @empty
                        <tr><td colspan="6" class="px-6 py-10 text-center text-[#4E7554]">Belum ada data pengguna.</td></tr>
                    @endforelse
                </tbody>
            </table>
        </div>
    </div>
</div>
@endsection