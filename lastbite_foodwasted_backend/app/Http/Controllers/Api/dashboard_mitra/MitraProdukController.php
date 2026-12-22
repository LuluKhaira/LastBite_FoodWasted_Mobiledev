<?php

namespace App\Http\Controllers\Api\dashboard_mitra;

use App\Http\Controllers\Controller;
use App\Http\Requests\SimpanProdukMitraRequest;
use App\Models\Kategori;
use App\Models\Mitra;
use App\Models\Notifikasi;
use App\Models\Produk;
use App\Services\ModerasiService;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class MitraProdukController extends Controller
{
    /** POST /api/mitra/produk : simpan produk (terbit) atau draf */
    public function store(SimpanProdukMitraRequest $request)
    {
        $mitra = $this->mitraDariRequest($request);

        if (! $mitra) {
            return response()->json(['success' => false, 'message' => 'Data mitra tidak ditemukan.'], 404);
        }
        if ($mitra->status_verifikasi !== 'disetujui') {
            return response()->json(['success' => false, 'message' => 'Akun mitra belum disetujui admin.'], 403);
        }
        if (ModerasiService::apakahMitraNonaktif($mitra)) {
            return response()->json([
                'success' => false,
                'message' => ModerasiService::pesanNonaktifMitra($mitra),
            ], 403);
        }

        $data = $request->validated();
        $skemaHarga = $data['skema_harga'] ?? (((int) ($data['harga'] ?? 1) === 0) ? 'sedekah' : 'diskon');
        $isSedekah = $skemaHarga === 'sedekah';

        $terbit = $request->boolean('terbit');

        // Validasi Aturan Harga Platform
        $aturan = \App\Models\AturanHarga::aktif();
        $hargaVal = $isSedekah ? 0 : (int) $data['harga'];
        $hargaAsliVal = $isSedekah ? (int) ($data['harga_asli'] ?? 0) : (int) $data['harga_asli'];

        if (!$isSedekah && $hargaVal > $hargaAsliVal) {
            throw ValidationException::withMessages([
                'harga' => ['Harga rescue tidak boleh melebihi harga normal produk.'],
            ]);
        }

        // Pengecualian: produk pakan/kompos dan produk skema sedekah (gratis/Rp 0)
        // dikecualikan dari batas minimal harga platform dan batas maksimal diskon.
        if ($data['tipe'] === 'dimakan' && !$isSedekah) {
            if ($aturan->min_harga > 0 && $hargaVal < $aturan->min_harga) {
                throw ValidationException::withMessages([
                    'harga' => ['Harga minimal Rp ' . number_format($aturan->min_harga, 0, ',', '.') . '.'],
                ]);
            }
            if ($hargaAsliVal > 0) {
                $diskon = (($hargaAsliVal - $hargaVal) / $hargaAsliVal) * 100;
                if ($diskon > $aturan->max_diskon) {
                    throw ValidationException::withMessages([
                        'harga' => ['Diskon maksimal ' . $aturan->max_diskon . '% (diskon saat ini ' . round($diskon, 1) . '%).'],
                    ]);
                }
            }
        }

        // Input dari Flutter dianggap waktu WIB bila tidak membawa offset zona waktu
        $kadaluarsa = ! empty($data['kadaluarsa'])
            ? Carbon::parse($data['kadaluarsa'], 'Asia/Jakarta')->setTimezone('Asia/Jakarta')
            : null;

        // Foto lama hanya boleh dipakai kalau memang milik mitra ini (dipakai fitur template)
        $gambarLama = null;
        if (! empty($data['gambar_lama'])) {
            $milikSendiri = DB::table('produks')
                ->where('id_mitra', $mitra->id_mitra)
                ->where('gambar', $data['gambar_lama'])
                ->exists();
            if ($milikSendiri) {
                $gambarLama = $data['gambar_lama'];
            }
        }

        if ($terbit) {
            // Foto wajib ada jika diterbitkan (kecuali pakai gambar lama)
            if (! $request->hasFile('foto') && ! $gambarLama) {
                throw ValidationException::withMessages(['foto' => ['Foto makanan wajib diunggah.']]);
            }

            // Kadaluarsa harus di masa depan
            if ($kadaluarsa && $kadaluarsa->lessThanOrEqualTo(now('Asia/Jakarta'))) {
                throw ValidationException::withMessages([
                    'kadaluarsa' => ['Waktu kadaluarsa harus setelah sekarang.'],
                ]);
            }

            // Cek jam batas pengambilan
            $batas = Carbon::today('Asia/Jakarta')->setTimeFromTimeString($data['waktu_selesai']);
            if ($batas->lessThanOrEqualTo(now('Asia/Jakarta'))) {
                throw ValidationException::withMessages([
                    'waktu_selesai' => ['Batas pengambilan harus lebih lambat dari jam sekarang.'],
                ]);
            }

            // Batas pengambilan tidak boleh melewati jam tutup toko (pengaturan Jam Buka)
            $this->periksaJamOperasional($mitra, $data['waktu_selesai']);
        }

        $gambar = $gambarLama;
        if ($request->hasFile('foto')) {
            $gambar = $request->file('foto')->store('produk', 'public');
        }

        $hargaFinal = $isSedekah ? 0 : (int) $data['harga'];
        // Terjemahkan nama kategori ke kategori_id
        $kategoriModel = Kategori::aktif()->where('nama', $data['kategori'])->first();
        if (! $kategoriModel) {
            throw ValidationException::withMessages([
                'kategori' => ['Kategori produk tidak ditemukan atau sedang nonaktif.'],
            ]);
        }

        $tipeProduk = $kategoriModel->tipe;
        $isBersedia = ($tipeProduk === 'dimakan') && $request->boolean('bersedia_dialihkan');

        $targetKategoriId = null;
        $targetKategoriNama = null;
        if ($isBersedia) {
            if (!empty($data['target_kategori_pengalihan'])) {
                $targetModel = Kategori::aktif()
                    ->where('nama', $data['target_kategori_pengalihan'])
                    ->whereIn('tipe', ['olahan_dapur', 'pakan', 'kompos'])
                    ->first();
                if ($targetModel) {
                    $targetKategoriId = $targetModel->id;
                    $targetKategoriNama = $targetModel->nama;
                }
            }
            if (!$targetKategoriId) {
                $targetKategoriId = $kategoriModel->tujuan_id;
                $targetKategoriNama = $kategoriModel->tujuan?->nama ?? Produk::KATEGORI_EXPIRED;
            }
        }

        $kategoriAsliNama = $kategoriModel->nama;
        $kategoriAsliId   = $kategoriModel->id;

        $stokPaket = (int) ($data['stok_paket'] ?? $data['stok'] ?? 1);
        $porsiPerPaket = isset($data['porsi_per_paket']) && $data['porsi_per_paket'] !== ''
            ? (int) $data['porsi_per_paket']
            : null;
        $detailIsiPaket = isset($data['detail_isi_paket']) && trim((string) $data['detail_isi_paket']) !== ''
            ? trim((string) $data['detail_isi_paket'])
            : null;

        // SIMPAN KE DATABASE
        $id = DB::table('produks')->insertGetId([
            'id_mitra'                   => $mitra->id_mitra,
            'kategori_id'                => $kategoriModel->id,
            'nama'                       => trim($data['nama']),
            'deskripsi'                  => $data['deskripsi'] ?? null,
            'tipe'                       => $tipeProduk,
            'kategori'                   => $kategoriModel->nama,
            'kategori_asli'              => $kategoriAsliNama,
            'kategori_asli_id'           => $kategoriAsliId,
            'skema_harga'                => $skemaHarga,
            'gambar'                     => $gambar,
            'harga'                      => $hargaFinal,
            'harga_asli'                 => $hargaAsliVal,
            'satuan'                     => '/paket',
            'stok'                       => $stokPaket,
            'stok_paket'                 => $stokPaket,
            'porsi_per_paket'            => $porsiPerPaket,
            'detail_isi_paket'           => $detailIsiPaket,
            'kuota'                      => $stokPaket,
            'waktu_mulai'                => $data['waktu_mulai'] . ':00',
            'waktu_selesai'              => $data['waktu_selesai'] . ':00',
            'kadaluarsa'                 => $kadaluarsa?->format('Y-m-d H:i:s'),
            // Konfigurasi pengalihan produk (hanya untuk produk konsumsi manusia)
            'bersedia_dialihkan'         => $isBersedia,
            'target_kategori_pengalihan' => $targetKategoriNama,
            'target_kategori_id'         => $targetKategoriId,
            'perkiraan_berat_per_paket'  => $isBersedia ? (float) ($data['perkiraan_berat_per_paket'] ?? 0) : null,
            'status_pengalihan'          => $isBersedia ? Produk::STATUS_PENGALIHAN_AKAN : Produk::STATUS_PENGALIHAN_TIDAK,
            'aktif'                      => $terbit ? 1 : 0,
            'draf'                       => ! $terbit,
            'created_at'                 => now(),
            'updated_at'                 => now(),
        ]);

        if ($terbit) {
            Notifikasi::kirimKeMitra(
                (int) $mitra->id_mitra,
                'produk_tayang',
                'Produk Mulai Tayang',
                '"' . trim($data['nama']) . '" sudah tayang dan bisa dipesan pembeli.',
                'produk_tayang',
                'produk',
                $id
            );
        }

        return response()->json([
            'success' => true,
            'message' => $terbit ? 'Produk berhasil diterbitkan.' : 'Draf toko tersimpan.',
            'data'    => ['id' => $id, 'aktif' => $terbit],
        ], 201);
    }

    /** POST /api/mitra/produk/template : produk terakhir mitra, untuk fitur "Salin dari" */
    public function template(Request $request)
    {
        $mitra = $this->mitraDariRequest($request);

        if (! $mitra) {
            return response()->json(['success' => false, 'message' => 'Data mitra tidak ditemukan.'], 404);
        }

        $p = Produk::with('kategori')->where('id_mitra', $mitra->id_mitra)->orderByDesc('id')->first();

        if (! $p) {
            return response()->json(['success' => true, 'data' => null]);
        }

        $path = $p->gambar ? ltrim($p->gambar, '/') : null;
        if ($path && !str_starts_with($path, 'http://') && !str_starts_with($path, 'https://')) {
            if (str_starts_with($path, 'storage/')) {
                $path = substr($path, 8);
            }
            $imgUrl = request()->root() . '/api/foto/' . $path;
        } else {
            $imgUrl = $path;
        }

        return response()->json([
            'success' => true,
            'data' => [
                'nama'       => $p->nama,
                'kategori'   => $p->kategori,
                'harga_asli'       => $p->harga_asli,
                'harga'            => $p->harga,
                'stok'             => $p->stok,
                'stok_paket'       => (int) ($p->stok_paket ?? $p->stok ?? 1),
                'porsi_per_paket'  => $p->porsi_per_paket !== null ? (int) $p->porsi_per_paket : null,
                'detail_isi_paket' => $p->detail_isi_paket,
                'gambar'     => $p->gambar,
                'gambar_url' => $imgUrl,
            ],
        ]);
    }

    /**
     * Tolak bila batas pengambilan melewati jam tutup toko hari ini,
     * atau toko diatur libur hari ini. Belum diatur = tidak dibatasi.
     */
    private function periksaJamOperasional(Mitra $mitra, string $waktuSelesai): void
    {
        $jam = $mitra->jam_operasional;
        if (is_string($jam)) {
            $jam = json_decode($jam, true);
        }
        if (! is_array($jam) || empty($jam)) {
            return;
        }

        $namaHari = [1 => 'Senin', 2 => 'Selasa', 3 => 'Rabu', 4 => 'Kamis', 5 => 'Jumat', 6 => 'Sabtu', 7 => 'Minggu'];
        $hariIni  = now('Asia/Jakarta')->dayOfWeekIso;
        $atur     = collect($jam)->firstWhere('hari', $hariIni);

        if (! $atur) {
            return;
        }

        if (empty($atur['buka'])) {
            throw ValidationException::withMessages([
                'waktu_selesai' => ["Toko kamu diatur libur hari {$namaHari[$hariIni]}. Ubah di Jam Buka kalau ingin menerbitkan produk hari ini."],
            ]);
        }

        $selesai = substr($waktuSelesai, 0, 5);
        if ($selesai > $atur['tutup']) {
            throw ValidationException::withMessages([
                'waktu_selesai' => ["Batas pengambilan ({$selesai}) melewati jam tutup toko ({$atur['tutup']}). Ubah batas pengambilan atau atur ulang Jam Buka."],
            ]);
        }
    }

    /**
     * Cari mitra dari nomor WhatsApp yang dikirim Flutter.
     * Format nomor diseragamkan (08..., 628..., +628...) supaya tetap cocok
     * dengan nomor yang tersimpan di tabel mitras.
     */
    private function mitraDariRequest(Request $request): ?Mitra
    {
        $raw = $request->phone ?? $request->phoneNumber;
        if (! $raw) {
            return null;
        }

        // Ambil angka saja, lalu buang awalan 62 atau 0 supaya semua format jadi sama
        $angka = preg_replace('/[^0-9]/', '', $raw);
        if (str_starts_with($angka, '62')) {
            $angka = substr($angka, 2);
        }
        $inti = ltrim($angka, '0');

        if ($inti === '') {
            return null;
        }

        return Mitra::whereIn('no_whatsapp', [
            '0' . $inti,
            '62' . $inti,
            '+62' . $inti,
            $inti,
        ])->first();
    }
}