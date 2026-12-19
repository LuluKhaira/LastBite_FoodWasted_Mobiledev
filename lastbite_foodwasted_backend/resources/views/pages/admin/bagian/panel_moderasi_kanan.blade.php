<div class="space-y-4">
    {{-- Antrean Peninjauan Cepat (Ukuran Ringkas) --}}
    <section class="rounded-3xl bg-white p-5 shadow-sm border border-[#A7C957]/25">
        <div class="flex items-center justify-between gap-2">
            <h2 class="text-sm font-extrabold text-[#1D3E21]">Antrean Peninjauan</h2>
            @if ($rows->count())
                <span class="rounded-full bg-[#FFB07C]/35 px-2.5 py-0.5 text-[11px] font-bold text-[#2F5D34]">
                    {{ $rows->count() }} Menunggu
                </span>
            @endif
        </div>

        @if ($rows->isEmpty())
            <p class="mt-3 rounded-2xl bg-[#F8F6F2] p-4 text-xs font-semibold text-[#4E7554]">
                Belum ada pendaftaran mitra yang menunggu peninjauan.
            </p>
        @else
            <div class="mt-3 space-y-2 max-h-64 overflow-y-auto pr-1">
                @foreach ($rows as $r)
                    <a href="{{ $r['url'] }}" @click.prevent="pickMitra({{ $r['id'] }})"
                       :class="selected === {{ $r['id'] }} ? 'bg-[#A7C957]/25 border-[#2F5D34]/40' : 'bg-[#FAFBF7] border-[#A7C957]/20 hover:bg-[#F3F6EC]'"
                       class="flex items-center justify-between gap-2 rounded-2xl border px-3.5 py-2.5 transition">
                        <div class="min-w-0">
                            <p class="truncate text-xs font-extrabold text-[#1D3E21]">{{ $r['name'] }}</p>
                            <p class="truncate text-[11px] text-[#4E7554]">{{ $r['sub'] }} • {{ $r['wilayah'] }}</p>
                        </div>
                        <span class="shrink-0 rounded-full px-2 py-0.5 text-[10px] font-bold {{ $r['urgent'] ? 'bg-red-100 text-red-700' : 'bg-white text-[#4E7554]' }}">
                            {{ $r['short'] }}
                        </span>
                    </a>
                @endforeach
            </div>
        @endif

        <div class="mt-3 pt-2.5 border-t border-[#F1F3EF] flex justify-end">
            <a href="{{ route('admin.verifikasi') }}" class="text-xs font-bold text-[#2F5D34] hover:underline">
                Kelola semua verifikasi →
            </a>
        </div>
    </section>

    {{-- Panel Moderasi Detail Mitra (Ringkas) --}}
    <section id="panel-moderasi" x-ref="panel" class="scroll-mt-24 rounded-3xl bg-white p-5 shadow-sm border border-[#A7C957]/25">
        <div class="flex items-center justify-between">
            <p class="text-[11px] font-bold uppercase tracking-wide text-[#4E7554]">Panel Moderasi</p>
            <span x-cloak x-show="tab === 'mitra' && urgent.includes(selected)" x-transition.opacity
                  class="rounded-full bg-red-100 px-2.5 py-0.5 text-[10px] font-bold text-red-700">Mendesak</span>
        </div>
        <h3 class="mt-1 text-base font-extrabold text-[#1D3E21]">Detail Peninjauan</h3>

        <div class="mt-3">
            <div x-cloak x-show="selected === null"
                 class="rounded-2xl bg-[#F8F6F2] p-4 text-center text-xs text-[#4E7554]">
                <span class="material-symbols-outlined mb-1 block text-[#2F5D34] text-[26px]">fact_check</span>
                @if ($details->count())
                    Pilih mitra dari antrean di atas untuk meninjau dokumen &amp; keputusan.
                @else
                    Semua antrean peninjauan telah diproses.
                @endif
            </div>

            @foreach ($details as $d)
                <div x-cloak x-show="selected === {{ $d['id'] }}" x-transition class="space-y-3">
                    <div class="flex items-center gap-3 rounded-2xl bg-[#A7C957]/20 p-3">
                        <div class="grid h-10 w-10 shrink-0 place-items-center rounded-xl bg-[#A7C957] text-sm font-extrabold text-[#2F5D34]">
                            {{ $d['initial'] }}
                        </div>
                        <div class="min-w-0 leading-snug">
                            <p class="truncate text-sm font-extrabold text-[#1D3E21]">{{ $d['name'] }}</p>
                            <p class="text-[11px] font-bold text-[#2F5D34]">{{ $d['code'] }} • {{ $d['wa'] }}</p>
                        </div>
                    </div>

                    <div class="text-xs text-[#4E7554] space-y-1">
                        <p><b class="text-[#2F5D34]">Alamat:</b> {{ $d['alamat'] }}</p>
                        <p><b class="text-[#2F5D34]">Pengajuan:</b> {{ $d['waktu'] }}</p>
                    </div>

                    <div class="space-y-1.5">
                        @foreach ($d['docs'] as $doc)
                            @php
                                $docData = [
                                    'url' => $doc['url'],
                                    'name' => $doc['name'],
                                    'desc' => $doc['desc'],
                                    'pdf' => str_ends_with(strtolower($doc['name']), '.pdf'),
                                ];
                            @endphp
                            <div class="flex items-center justify-between gap-2 rounded-xl bg-[#F8F6F2] px-3 py-2 text-xs">
                                <span class="truncate font-semibold text-[#1D3E21]">{{ $doc['desc'] }}</span>
                                <button type="button" @click="openDoc(@js($docData))"
                                        class="inline-flex items-center gap-1 font-bold text-[#2F5D34] hover:underline cursor-pointer shrink-0">
                                    <span class="material-symbols-outlined text-[16px]">visibility</span> Lihat
                                </button>
                            </div>
                        @endforeach
                    </div>

                    <form method="POST" action="{{ route('admin.mitra.setujui', $d['id']) }}">
                        @csrf
                        <button type="submit"
                                class="flex w-full items-center justify-center gap-1.5 rounded-xl bg-[#A7C957] py-2.5 text-xs font-extrabold text-[#1D3E21] hover:brightness-95 transition cursor-pointer">
                            <span class="material-symbols-outlined text-[17px]">check_circle</span>
                            Setujui Mitra
                        </button>
                    </form>

                    <form method="POST" action="{{ route('admin.mitra.tolak', $d['id']) }}" class="space-y-2">
                        @csrf
                        <input type="text" name="alasan" required maxlength="255"
                               placeholder="Alasan penolakan..."
                               class="w-full rounded-xl border border-gray-200 bg-[#F8F6F2] px-3 py-2 text-xs focus:border-[#2F5D34] focus:outline-none">
                        <button type="submit"
                                class="flex w-full items-center justify-center gap-1.5 rounded-xl bg-red-100 py-2 text-xs font-extrabold text-red-700 hover:bg-red-200 transition cursor-pointer">
                            <span class="material-symbols-outlined text-[16px]">cancel</span>
                            Tolak Pendaftaran
                        </button>
                    </form>
                </div>
            @endforeach
        </div>
    </section>

    {{-- Aktivitas Moderasi Terkini (Ringkas) --}}
    <section class="rounded-3xl bg-white p-5 shadow-sm border border-[#A7C957]/25">
        <h3 class="text-sm font-extrabold text-[#1D3E21]">Aktivitas Moderasi Terkini</h3>
        <ul class="mt-3 space-y-2.5 text-xs">
            @forelse ($activities as $a)
                <li class="flex items-start justify-between gap-2">
                    <span class="font-semibold text-[#1D3E21] leading-snug">{{ $a['text'] }}</span>
                    <span class="whitespace-nowrap text-[11px] font-semibold text-[#4E7554]">{{ $a['time'] }}</span>
                </li>
            @empty
                <li class="text-[#4E7554]">Belum ada aktivitas moderasi.</li>
            @endforelse
        </ul>
    </section>
</div>
