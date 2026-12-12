<?php

namespace App\Http\Controllers\Api\dashboard_mitra;

use App\Http\Controllers\Controller;
use App\Models\Kategori;
use App\Models\Mitra;
use App\Models\Notifikasi;
use App\Models\Produk;
use App\Services\ModerasiService;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class MitraProdukController extends Controller
{
    // Cadangan bila tabel kategoris belum ada. Sumber utama: tabel kategoris (diatur admin).
    private const KATEGORI = [
        // Kategori Manusia
        'Roti & Pastry', 'Roti Tawar', 'Siap Santap', 'Sayur & Buah',
        // Kategori Olahan Dapur
        'Olahan Dapur',
    ];

    /** POST /api/mitra/produk : simpan produk (terbit) atau draf */
    public function store(Request $request)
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

        // VALIDASI DIPERBARUI (Menambahkan skema_harga, deskripsi, tipe, kuota, waktu_mulai)
        $skemaHarga = $request->input('skema_harga');
        if (empty($skemaHarga)) {
            $skemaHarga = ((int) $request->input('harga', 1) === 0) ? 'sedekah' : 'diskon';
        }
        $isSedekah = $skemaHarga === 'sedekah';

        $hargaRule = $isSedekah
            ? 'nullable|integer|in:0'
            : 'required|integer|min:1|lt:harga_asli';

        if ($request->input('tipe') === 'olahan dapur' || $request->input('tipe') === 'kompos' || $request->input('tipe') === 'pakan') {
            $request->merge(['tipe' => 'olahan_dapur']);
        }

        $data = $request->validate([
            'phone'         => 'required|string',
            'nama'          => 'required|string|max:255',
            'deskripsi'     => 'nullable|string',
            'tipe'          => 'required|string|in:dimakan,olahan_dapur',
            'kategori'      => ['required', Rule::in($this->namaKategori())],
            'skema_harga'   => 'nullable|string|in:diskon,sedekah',
            'harga_asli'    => $isSedekah ? 'nullable|integer|min:0|max:99999999' : 'required|integer|min:1|max:99999999',
            'harga'         => $hargaRule,
            'stok'          => 'required|integer|min:1|max:999',
            'kuota'         => 'required|integer|min:1|max:999',
            'waktu_mulai'   => 'required|date_format:H:i',
            'waktu_selesai' => 'required|date_format:H:i',
            'kadaluarsa'    => 'required_if:tipe,dimakan|nullable|date',
            'terbit'        => 'required|boolean',
            'foto'          => 'nullable|image|max:5120',
            'gambar_lama'   => 'nullable|string|max:255',
            'bersedia_dialihkan'        => 'nullable|boolean',
            'target_kategori_pengalihan' => 'nullable|string|max:255',
            'perkiraan_berat_per_paket'  => 'nullable|numeric|min:0',
        ], [
            'nama.required'      => 'Nama produk wajib diisi.',
            'kategori.required'  => 'Pilih kategori produk.',
            'kategori.in'        => 'Kategori tidak valid.',
            'harga_asli.required' => 'Harga asli wajib diisi.',
            'harga_asli.min'     => 'Harga asli harus lebih dari Rp 0.',
            'harga.required'     => 'Harga diskon wajib diisi.',
            'harga.min'          => 'Harga diskon harus lebih besar dari Rp 0.',
            'harga.lt'           => 'Harga Lastbite harus lebih hemat dari harga normal toko.',
            'harga.in'           => 'Untuk produk Sedekah, harga produk harus Rp 0.',
            'stok.min'           => 'Jumlah stok minimal 1.',
            'waktu_selesai.date_format' => 'Format jam batas pengambilan tidak valid.',
            'kadaluarsa.required' => 'Tanggal dan jam kadaluarsa wajib diisi.',
            'kadaluarsa.date'    => 'Format tanggal kadaluarsa tidak valid.',
            'foto.image'         => 'File harus berupa gambar.',
            'foto.max'           => 'Ukuran foto maksimal 5 MB.',
        ]);

        $terbit = $request->boolean('terbit');

        // Validasi Aturan Harga Platform
        $aturan = \App\Models\AturanHarga::aktif();
        $hargaVal = $isSedekah ? 0 : (int) $data['harga'];
        $hargaAsliVal = $isSedekah ? (int) ($data['harga_asli'] ?? 0) : (int) $data['harga_asli'];

        if (!$isSedekah && $hargaVal > $hargaAsliVal) {
            throw ValidationException::withMessages([
                'harga' => ['Harga jual tidak boleh lebih mahal dari harga asli.'],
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
            'stok'                       => (int) $data['stok'],
            'kuota'                      => (int) $data['kuota'],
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
                'harga_asli' => $p->harga_asli,
                'harga'      => $p->harga,
                'stok'       => $p->stok,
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

    /** Nama kategori aktif dari tabel kategoris (cadangan: daftar tetap di atas). */
    private function namaKategori(): array
    {
        try {
            $nama = Kategori::aktif()->pluck('nama')->all();
        } catch (\Throwable $e) {
            $nama = [];
        }

        return $nama ?: self::KATEGORI;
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