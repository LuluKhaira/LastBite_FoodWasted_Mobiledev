<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Mitra;
use App\Models\Pesanan;
use App\Models\Produk;
use App\Models\Ulasan;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class UlasanController extends Controller
{
    /**
     * POST /api/ulasan
     * Simpan ulasan pelanggan untuk pesanan yang sudah selesai.
     */
    public function store(Request $request)
    {
        $request->validate([
            'kode_pesanan'   => 'nullable|string',
            'id_pesanan'     => 'nullable|integer',
            'rating'         => 'required|integer|min:1|max:5',
            'komentar'       => 'nullable|string|max:500',
            'ulasan'         => 'nullable|string|max:500',
            'tag'            => 'nullable|array|max:10',
            'tag.*'          => 'string|max:100',
            'tampilkan_nama' => 'nullable|boolean',
            'foto'           => 'nullable|image|mimes:jpg,jpeg,png,webp|max:2048',
        ], [
            'rating.required' => 'Pilih bintang 1 sampai 5 terlebih dahulu.',
            'rating.min'      => 'Rating minimal 1 bintang.',
            'rating.max'      => 'Rating maksimal 5 bintang.',
            'komentar.max'    => 'Komentar maksimal 500 karakter.',
            'ulasan.max'      => 'Komentar maksimal 500 karakter.',
            'foto.image'      => 'File foto tidak valid.',
            'foto.mimes'      => 'Foto harus berformat JPG, PNG, atau WEBP.',
            'foto.max'        => 'Ukuran foto maksimal 2 MB.',
        ]);

        // Pastikan maksimal hanya 1 foto (tolak jika caller mengirim array multi-foto > 1)
        if (is_array($request->file('foto')) && count($request->file('foto')) > 1) {
            return response()->json([
                'success' => false,
                'message' => 'Maksimal hanya boleh mengunggah 1 foto ulasan.',
            ], 422);
        }

        $kunci = $request->input('id_pesanan') ?? $request->input('kode_pesanan');
        if (empty($kunci)) {
            return response()->json([
                'success' => false,
                'message' => 'Pesanan wajib ditentukan.',
            ], 422);
        }

        $pesanan = Pesanan::where('user_id', $request->user()->id)
            ->where(function ($q) use ($kunci) {
                $q->where('id', $kunci)->orWhere('kode', $kunci);
            })
            ->first();

        if (! $pesanan) {
            return response()->json([
                'success' => false,
                'message' => 'Pesanan tidak ditemukan.',
            ], 404);
        }

        if (! in_array($pesanan->status, ['selesai', Pesanan::STATUS_COMPLETED], true)) {
            return response()->json([
                'success' => false,
                'message' => 'Ulasan hanya dapat diberikan untuk pesanan yang sudah selesai.',
            ], 422);
        }

        if (Ulasan::where('id_pesanan', $pesanan->id)->exists()) {
            return response()->json([
                'success' => false,
                'message' => 'Pesanan ini sudah pernah diulas.',
            ], 422);
        }

        // Telusuri id_mitra dengan fallback aman:
        // 1) kolom pesanans.id_mitra -> 2) produk_id -> produks.id_mitra -> 3) nama toko (penjual)
        $idMitra = $this->telusuriIdMitra($pesanan);
        $namaPenjualSnapshot = trim((string) $pesanan->penjual);

        if (! $idMitra && $namaPenjualSnapshot === '') {
            return response()->json([
                'success' => false,
                'message' => 'Data toko pada pesanan tidak ditemukan dan tidak dapat ditelusuri dari produk maupun nama toko.',
            ], 422);
        }

        $komentar = trim((string) ($request->input('komentar') ?? $request->input('ulasan') ?? ''));
        $tagList = array_values(array_filter(array_map(
            fn ($t) => trim((string) $t),
            (array) $request->input('tag', [])
        )));
        $fotoPath = null;
        if ($request->hasFile('foto')) {
            $fotoPath = $request->file('foto')->store('ulasan', 'public');
        }

        $ulasan = DB::transaction(function () use ($request, $pesanan, $idMitra, $komentar, $tagList, $fotoPath) {
            $u = Ulasan::create([
                'id_pesanan'     => $pesanan->id,
                'id_pengguna'    => $request->user()->id,
                'id_mitra'       => $idMitra,
                'rating'         => (int) $request->input('rating'),
                'komentar'       => $komentar !== '' ? $komentar : null,
                'tag'            => ! empty($tagList) ? $tagList : null,
                'foto'           => $fotoPath,
                'tampilkan_nama' => $request->boolean('tampilkan_nama', false),
            ]);

            $updatePesanan = ['rating' => (int) $request->input('rating')];
            if (! $pesanan->id_mitra && $idMitra) {
                $updatePesanan['id_mitra'] = $idMitra;
            }
            $pesanan->update($updatePesanan);

            return $u;
        });

        return response()->json([
            'success' => true,
            'message' => 'Terima kasih! Penilaianmu berhasil disimpan.',
            'data'    => $ulasan->load(['pesanan.mitra', 'mitra', 'pengguna'])->toApi(),
        ], 201);
    }

    private function telusuriIdMitra(Pesanan $pesanan): ?int
    {
        if ($pesanan->id_mitra && Mitra::where('id_mitra', $pesanan->id_mitra)->exists()) {
            return (int) $pesanan->id_mitra;
        }

        if ($pesanan->produk_id) {
            $dariProduk = Produk::where('id', $pesanan->produk_id)->value('id_mitra');
            if ($dariProduk && Mitra::where('id_mitra', $dariProduk)->exists()) {
                return (int) $dariProduk;
            }
        }

        $namaPenjual = mb_strtolower(trim((string) $pesanan->penjual));
        if ($namaPenjual !== '') {
            $dariNama = Mitra::whereRaw('LOWER(TRIM(nama_usaha)) = ?', [$namaPenjual])->value('id_mitra');
            if ($dariNama) {
                return (int) $dariNama;
            }
        }

        return null;
    }

    /**
     * GET /api/ulasan/menunggu
     * Daftar pesanan selesai milik pengguna yang belum diulas.
     */
    public function menunggu(Request $request)
    {
        $items = Pesanan::with(['mitra', 'produk', 'user', 'ulasan'])
            ->where('user_id', $request->user()->id)
            ->whereIn('status', ['selesai', Pesanan::STATUS_COMPLETED])
            ->whereNull('rating')
            ->doesntHave('ulasan')
            ->latest()
            ->get()
            ->map->toApi()
            ->values();

        return response()->json(['data' => $items]);
    }

    /**
     * GET /api/ulasan/saya
     * Daftar ulasan yang sudah dikirim pengguna.
     */
    public function saya(Request $request)
    {
        $items = Ulasan::with(['pesanan.mitra', 'mitra', 'pengguna'])
            ->where('id_pengguna', $request->user()->id)
            ->latest()
            ->get()
            ->map->toApi()
            ->values();

        return response()->json(['data' => $items]);
    }

    /**
     * GET /api/toko/{idMitra}/ulasan
     * Endpoint publik ringkasan & daftar ulasan toko (filter + pagination).
     */
    public function ulasanToko(Request $request, int $idMitra)
    {
        $mitra = Mitra::find($idMitra);
        if (! $mitra) {
            return response()->json([
                'success' => false,
                'message' => 'Toko tidak ditemukan.',
            ], 404);
        }

        // Hitung ringkasan keseluruhan toko (tidak terpengaruh filter daftar)
        $semua = Ulasan::where('id_mitra', $idMitra);
        $jumlah = (int) (clone $semua)->count();
        $rataRata = $jumlah > 0 ? round((float) (clone $semua)->avg('rating'), 1) : 0.0;

        $grupBintang = (clone $semua)
            ->select('rating', DB::raw('COUNT(*) as total'))
            ->groupBy('rating')
            ->pluck('total', 'rating')
            ->all();

        $perBintang = [];
        for ($b = 5; $b >= 1; $b--) {
            $perBintang[(string) $b] = (int) ($grupBintang[$b] ?? 0);
        }

        $denganFoto = (int) (clone $semua)
            ->whereNotNull('foto')
            ->where('foto', '!=', '')
            ->count();

        $denganKomentar = (int) (clone $semua)
            ->whereNotNull('komentar')
            ->where('komentar', '!=', '')
            ->count();

        // Filter daftar ulasan
        $query = Ulasan::with(['pesanan.mitra', 'mitra', 'pengguna'])
            ->where('id_mitra', $idMitra);

        $filter = strtolower(trim((string) $request->query('filter', 'semua')));
        if (in_array($filter, ['1', '2', '3', '4', '5'], true)) {
            $query->where('rating', (int) $filter);
        } elseif ($filter === 'dengan_foto') {
            $query->whereNotNull('foto')->where('foto', '!=', '');
        } elseif ($filter === 'dengan_komentar') {
            $query->whereNotNull('komentar')->where('komentar', '!=', '');
        }

        if ($request->filled('bintang') && in_array((int) $request->query('bintang'), [1, 2, 3, 4, 5], true)) {
            $query->where('rating', (int) $request->query('bintang'));
        }
        if ($request->boolean('dengan_foto')) {
            $query->whereNotNull('foto')->where('foto', '!=', '');
        }
        if ($request->boolean('dengan_komentar')) {
            $query->whereNotNull('komentar')->where('komentar', '!=', '');
        }

        $perPage = max(1, min(50, (int) $request->query('per_page', 10)));
        $paginator = $query->latest()->paginate($perPage);

        return response()->json([
            'ringkasan' => [
                'id_mitra'        => $mitra->id_mitra,
                'nama_usaha'      => $mitra->nama_usaha,
                'rata_rata'       => $rataRata,
                'jumlah'          => $jumlah,
                'per_bintang'     => $perBintang,
                'dengan_foto'     => $denganFoto,
                'dengan_komentar' => $denganKomentar,
            ],
            'data' => collect($paginator->items())->map->toApi()->values(),
            'meta' => [
                'current_page' => $paginator->currentPage(),
                'last_page'    => $paginator->lastPage(),
                'per_page'     => $paginator->perPage(),
                'total'        => $paginator->total(),
            ],
        ]);
    }
}
