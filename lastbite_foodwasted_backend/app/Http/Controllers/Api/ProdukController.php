<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\TambahProdukRequest;
use App\Models\Kategori;
use App\Models\PengalihanKategori;
use App\Models\Produk;
use App\Models\Ulasan;
use Illuminate\Http\Request;

class ProdukController extends Controller
{
    public function index(Request $r)
    {
        $q = Produk::with(['mitra', 'kategori', 'kategoriAsli', 'targetKategori'])
            ->where('aktif', true)
            ->where(function ($w) {
                $w->where('draf', false)->orWhereNull('draf');
            });

        $now = now('Asia/Jakarta');
        $q->whereHas('mitra', function ($m) use ($now) {
            $m->where('status_verifikasi', 'disetujui')
                ->where(function ($w) use ($now) {
                    $w->whereNull('dinonaktifkan_sampai')
                        ->orWhere('dinonaktifkan_sampai', '<=', $now);
                });
        });

        // Produk konsumsi manusia yang sudah lewat kadaluarsa tidak ditampilkan.
        $q->where(function ($w) {
            $w->where('tipe', '!=', Produk::TIPE_DIMAKAN)
                ->orWhereNull('kadaluarsa')
                ->orWhere('kadaluarsa', '>', now('Asia/Jakarta'));
        });

        if ($r->filled('tipe')) {
            if ($r->tipe === 'ternak' || $r->tipe === 'olahan_dapur' || $r->tipe === 'olahan dapur') {
                $q->whereIn('tipe', [Produk::TIPE_OLAHAN_DAPUR, Produk::TIPE_PAKAN, Produk::TIPE_KOMPOS]);
            } else {
                $q->where('tipe', $r->tipe);
            }
        }

        $kategori = array_values(array_filter((array) $r->input('kategori', [])));
        if (!empty($kategori)) {
            $q->whereIn('kategori', $kategori);
        }

        if ($r->filled('q')) {
            $s = '%' . $r->q . '%';
            $q->where(fn($w) => $w->where('nama', 'like', $s)
                ->orWhereHas('mitra', fn($m) => $m->where('nama_usaha', 'like', $s)));
        }

        if ($r->boolean('tersedia')) {
            $q->where('stok', '>', 0);
        }

        if ($r->filled('harga_min')) {
            $q->where('harga', '>=', (int) $r->harga_min);
        }
        if ($r->filled('harga_max')) {
            $q->where('harga', '<=', (int) $r->harga_max);
        }

        if ($r->urutan === 'Harga Terendah') {
            $q->orderBy('harga')->orderByDesc('rating');
        } else {
            $q->orderByDesc('rating')->orderByDesc('id');
        }

        $lat = $r->filled('lat') ? (float) $r->lat : null;
        $lng = $r->filled('lng') ? (float) $r->lng : null;

        $produkKoleksi = $q->get();
        $ringkasanMap = Ulasan::ringkasanPerMitra($produkKoleksi->pluck('id_mitra')->all());

        $items = $produkKoleksi->map(function (Produk $p) use ($lat, $lng, $ringkasanMap) {
            $ringkasanToko = $ringkasanMap[(int) $p->id_mitra] ?? ['rata_rata' => 0.0, 'jumlah' => 0];
            return $p->toApi($lat, $lng, $ringkasanToko);
        });

        if ($lat !== null && $lng !== null && $r->filled('jarak')) {
            $max = (float) $r->jarak;
            if ($max < 10) {
                $items = $items->filter(fn($i) => $i['jarak_km'] === null || $i['jarak_km'] <= $max);
            }
        }

        if ($r->urutan === 'Jarak Terdekat') {
            $items = $items->sortBy(fn($i) => $i['jarak_km'] ?? 9999);
        }

        return response()->json(['data' => $items->values()]);
    }

    public function show(Produk $produk)
    {
        return response()->json(['data' => $produk->load(['mitra', 'kategori', 'kategoriAsli', 'targetKategori'])->toApi()]);
    }

    /**
     * GET /api/produk/opsi-pengalihan?kategori=Roti%20%26%20Pastry
     */
    public function opsiPengalihan(Request $request)
    {
        $kategori = (string) $request->input('kategori', '');

        return response()->json([
            'default_untuk_kategori' => $kategori
                ? PengalihanKategori::cariTujuan($kategori)
                : null,
            'opsi_tujuan' => PengalihanKategori::semuaTujuan(),
        ]);
    }

    /**
     * POST /api/mitra/produk/alihkan
     */
    public function alihkanManual(Request $request)
    {
        $request->validate([
            'id'                         => 'required|numeric',
            'target_kategori_pengalihan' => 'required|string',
            'tipe_tujuan'                => 'nullable|in:olahan_dapur,pakan,kompos',
        ]);

        $produk = Produk::find($request->id);
        if (!$produk) {
            return response()->json(['message' => 'Produk tidak ditemukan'], 404);
        }

        $ok = $produk->alihkan(
            $request->target_kategori_pengalihan,
            $request->tipe_tujuan
        );

        if (!$ok) {
            return response()->json(['message' => 'Produk sudah pernah dialihkan'], 422);
        }

        return response()->json([
            'message' => 'Produk berhasil dialihkan',
            'data'    => $produk->fresh()->toApi(),
        ]);
    }

    // --- TAMBAH PRODUK ---
    public function tambah(TambahProdukRequest $request)
    {
        $request->validated();
        $skemaHarga = $request->skema_harga ?? (((int) $request->harga === 0) ? 'sedekah' : 'diskon');
        $isSedekah = ($skemaHarga === 'sedekah') || ((int) $request->harga === 0);

        $rawPhone = (string) $request->phone;
        $bersih = preg_replace('/[^0-9]/', '', $rawPhone);
        $mitra = \App\Models\Mitra::whereIn('no_whatsapp', array_unique([
            $rawPhone,
            $bersih,
            '0' . ltrim($bersih, '0'),
            '62' . ltrim($bersih, '0'),
            '+' . $bersih,
        ]))->first();
        if (!$mitra) {
            return response()->json(['message' => 'Mitra tidak ditemukan'], 404);
        }

        $gambarPath = null;
        if ($request->hasFile('foto')) {
            $file = $request->file('foto');
            $namaFile = time() . '_' . $file->getClientOriginalName();
            $file->move(public_path('storage/produk'), $namaFile);
            $gambarPath = 'produk/' . $namaFile;
        }

        $kategoriModel = Kategori::aktif()->where('nama', $request->kategori)->first();
        if (!$kategoriModel) {
            throw \Illuminate\Validation\ValidationException::withMessages([
                'kategori' => ['Kategori produk tidak ditemukan atau sedang nonaktif.'],
            ]);
        }

        $tipe = $kategoriModel->tipe;

        $targetKategoriId = null;
        $targetKategoriNama = null;
        if ($tipe === Produk::TIPE_DIMAKAN) {
            if ($request->filled('target_kategori_pengalihan')) {
                $targetKat = Kategori::aktif()->where('nama', $request->target_kategori_pengalihan)->first();
                $targetKategoriId = $targetKat?->id ?? $kategoriModel->tujuan_id;
                $targetKategoriNama = $targetKat?->nama ?? $kategoriModel->tujuan?->nama;
            } else {
                $targetKategoriId = $kategoriModel->tujuan_id;
                $targetKategoriNama = $kategoriModel->tujuan?->nama;
            }
        }

        $hargaFinal = $isSedekah ? 0 : (int)$request->harga;
        $hargaAsliVal = $isSedekah ? (int)($request->harga_asli ?? 0) : (int)$request->harga_asli;

        if (!$isSedekah && $hargaFinal > $hargaAsliVal) {
            throw \Illuminate\Validation\ValidationException::withMessages([
                'harga' => ['Harga rescue tidak boleh melebihi harga normal produk.'],
            ]);
        }

        // Validasi Aturan Harga Platform
        $aturan = \App\Models\AturanHarga::aktif();
        if ($tipe === Produk::TIPE_DIMAKAN && !$isSedekah) {
            if ($aturan->min_harga > 0 && $hargaFinal < $aturan->min_harga) {
                throw \Illuminate\Validation\ValidationException::withMessages([
                    'harga' => ['Harga minimal Rp ' . number_format($aturan->min_harga, 0, ',', '.') . '.'],
                ]);
            }
            if ($hargaAsliVal > 0) {
                $diskon = (($hargaAsliVal - $hargaFinal) / $hargaAsliVal) * 100;
                if ($diskon > $aturan->max_diskon) {
                    throw \Illuminate\Validation\ValidationException::withMessages([
                        'harga' => ['Diskon maksimal ' . $aturan->max_diskon . '% (diskon saat ini ' . round($diskon, 1) . '%).'],
                    ]);
                }
            }
        }

        $stokPaket = (int) ($request->stok_paket ?? $request->stok ?? 1);
        $porsiPerPaket = $request->filled('porsi_per_paket') ? (int) $request->porsi_per_paket : null;
        $detailIsiPaket = $request->filled('detail_isi_paket') ? trim((string) $request->detail_isi_paket) : null;

        $produk = Produk::create([
            'id_mitra'                   => $mitra->id_mitra,
            'kategori_id'                => $kategoriModel->id,
            'nama'                       => $request->nama,
            'deskripsi'                  => $request->deskripsi ?? '-',
            'detail_isi_paket'           => $detailIsiPaket,
            'porsi_per_paket'            => $porsiPerPaket,
            'tipe'                       => $tipe,
            'kategori'                   => $kategoriModel->nama,
            'kategori_asli'              => $kategoriModel->nama,
            'kategori_asli_id'           => $kategoriModel->id,
            'skema_harga'                => $skemaHarga,
            'gambar'                     => $gambarPath,
            'harga'                      => $hargaFinal,
            'harga_asli'                 => $hargaAsliVal,
            'satuan'                     => '/paket',
            'stok'                       => $stokPaket,
            'stok_paket'                 => $stokPaket,
            'kuota'                      => $request->kuota ?? $stokPaket,
            'waktu_mulai'                => $request->waktu_mulai ?? '00:00',
            'waktu_selesai'              => $request->waktu_selesai ?? '23:59',
            'aktif'                      => $request->terbit ?? 1,
            'kadaluarsa'                 => $request->kadaluarsa,
            'target_kategori_pengalihan' => $targetKategoriNama,
            'target_kategori_id'         => $targetKategoriId,
        ]);

        return response()->json(['message' => 'Produk berhasil ditambahkan', 'data' => $produk], 201);
    }

    // --- EDIT PRODUK ---
    public function update(Request $request)
    {
        if (! $request->filled('stok_paket') && $request->filled('stok')) {
            $request->merge(['stok_paket' => $request->input('stok')]);
        }

        $request->validate([
            'id'                         => 'required|numeric',
            'nama'                       => 'required|string|max:255',
            'deskripsi'                  => 'nullable|string',
            'detail_isi_paket'           => Produk::aturanDetailIsiPaket(),
            'porsi_per_paket'            => 'nullable|integer|min:1|max:100',
            'harga'                      => 'required|numeric|min:0',
            'harga_asli'                 => 'nullable|numeric|min:0',
            'stok_paket'                 => 'required|integer|min:1|max:999',
            'stok'                       => 'nullable|numeric',
            'kadaluarsa'                 => 'nullable|date',
            'bersedia_dialihkan'         => 'nullable|boolean',
            'target_kategori_pengalihan' => 'nullable|string',
            'perkiraan_berat_per_paket'  => 'nullable|numeric|min:0',
        ], [
            'stok_paket.required' => 'Jumlah paket tersedia wajib diisi.',
            'stok_paket.min'      => 'Jumlah paket tersedia minimal 1.',
            'porsi_per_paket.min' => 'Porsi per paket minimal 1 orang.',
        ]);

        $produk = Produk::find($request->id);
        if (!$produk) {
            return response()->json(['message' => 'Produk tidak ditemukan'], 404);
        }

        $hargaVal = (int) $request->harga;
        $hargaAsliVal = (int) ($request->harga_asli ?? 0);
        $isSedekah = ($produk->skema_harga === 'sedekah') || ($hargaVal === 0);
        if ($isSedekah) {
            $hargaVal = 0;
        } elseif ($hargaAsliVal > 0 && $hargaVal > $hargaAsliVal) {
            throw \Illuminate\Validation\ValidationException::withMessages([
                'harga' => ['Harga rescue tidak boleh melebihi harga normal produk.'],
            ]);
        }

        // Validasi Aturan Harga Platform
        $aturan = \App\Models\AturanHarga::aktif();
        if ($produk->tipe === Produk::TIPE_DIMAKAN && !$isSedekah) {
            if ($aturan->min_harga > 0 && $hargaVal < $aturan->min_harga) {
                throw \Illuminate\Validation\ValidationException::withMessages([
                    'harga' => ['Harga minimal Rp ' . number_format($aturan->min_harga, 0, ',', '.') . '.'],
                ]);
            }
            if ($hargaAsliVal > 0) {
                $diskon = (($hargaAsliVal - $hargaVal) / $hargaAsliVal) * 100;
                if ($diskon > $aturan->max_diskon) {
                    throw \Illuminate\Validation\ValidationException::withMessages([
                        'harga' => ['Diskon maksimal ' . $aturan->max_diskon . '% (diskon saat ini ' . round($diskon, 1) . '%).'],
                    ]);
                }
            }
        }

        $kategoriId = $produk->kategori_id;
        $kategoriNama = $produk->kategori;
        $tipe = $produk->tipe;
        if ($request->filled('kategori')) {
            $kategoriModel = Kategori::aktif()->where('nama', $request->kategori)->first();
            if (!$kategoriModel) {
                throw \Illuminate\Validation\ValidationException::withMessages([
                    'kategori' => ['Kategori produk tidak ditemukan atau sedang nonaktif.'],
                ]);
            }
            $kategoriId = $kategoriModel->id;
            $kategoriNama = $kategoriModel->nama;
            $tipe = $kategoriModel->tipe;
        }

        $bersedia = $request->has('bersedia_dialihkan')
            ? $request->boolean('bersedia_dialihkan')
            : $produk->bersedia_dialihkan;

        $targetKategoriId = null;
        $targetKategoriNama = null;
        if ($bersedia) {
            $targetInput = $request->target_kategori_pengalihan ?? $produk->target_kategori_pengalihan;
            if ($targetInput) {
                $targetModel = Kategori::aktif()
                    ->where('nama', $targetInput)
                    ->whereIn('tipe', ['olahan_dapur', 'pakan', 'kompos'])
                    ->first();
                $targetKategoriId = $targetModel?->id ?? $produk->target_kategori_id;
                $targetKategoriNama = $targetModel?->nama ?? $targetInput;
            }
        }

        $stokPaket = (int) ($request->stok_paket ?? $request->stok ?? $produk->stok_paket ?? 1);
        $porsiPerPaket = $request->exists('porsi_per_paket')
            ? ($request->filled('porsi_per_paket') ? (int) $request->porsi_per_paket : null)
            : $produk->porsi_per_paket;
        $detailIsiPaket = $request->exists('detail_isi_paket')
            ? ($request->filled('detail_isi_paket') ? trim((string) $request->detail_isi_paket) : null)
            : $produk->detail_isi_paket;

        $produk->update([
            'kategori_id'                => $kategoriId,
            'kategori'                   => $kategoriNama,
            'tipe'                       => $tipe,
            'nama'                       => trim((string) $request->nama),
            'deskripsi'                  => $request->deskripsi ?? $produk->deskripsi,
            'detail_isi_paket'           => $detailIsiPaket,
            'porsi_per_paket'            => $porsiPerPaket,
            'harga_asli'                 => $hargaAsliVal,
            'harga'                      => $hargaVal,
            'satuan'                     => '/paket',
            'stok'                       => $stokPaket,
            'stok_paket'                 => $stokPaket,
            'kuota'                      => max((int) $produk->kuota, $stokPaket),
            'kadaluarsa'                 => $request->kadaluarsa ?? $produk->kadaluarsa,
            'bersedia_dialihkan'         => $bersedia,
            'target_kategori_pengalihan' => $targetKategoriNama,
            'target_kategori_id'         => $targetKategoriId,
            'perkiraan_berat_per_paket'  => $bersedia
                ? ($request->has('perkiraan_berat_per_paket') ? (float) $request->perkiraan_berat_per_paket : $produk->perkiraan_berat_per_paket)
                : null,
        ]);

        return response()->json(['message' => 'Produk berhasil diperbarui', 'data' => $produk->fresh()->toApi()], 200);
    }

    /**
     * GET /api/foto/{path}
     * Menampilkan file foto produk secara langsung lewat response file API
     */
    public function tampilFoto($path)
    {
        $path = ltrim($path, '/');
        if (str_starts_with($path, 'storage/')) {
            $path = substr($path, 8);
        }

        $candidates = [
            storage_path('app/public/' . $path),
            storage_path('app/public/produk/' . $path),
            public_path('storage/' . $path),
            public_path('storage/produk/' . $path),
            public_path('images/' . $path),
            storage_path('app/' . $path),
        ];

        foreach ($candidates as $filePath) {
            if (file_exists($filePath) && !is_dir($filePath)) {
                $mimeType = mime_content_type($filePath) ?: 'image/jpeg';
                $content = @file_get_contents($filePath);
                if ($content !== false) {
                    return response($content, 200, [
                        'Content-Type' => $mimeType,
                        'Content-Length' => strlen($content),
                        'Access-Control-Allow-Origin' => '*',
                        'Cache-Control' => 'public, max-age=86400',
                    ]);
                }
            }
        }

        return response()->json(['message' => 'Foto tidak ditemukan: ' . $path], 404);
    }
}