<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\DB;

class Ulasan extends Model
{
    protected $table = 'ulasans';

    protected $fillable = [
        'id_pesanan',
        'id_pengguna',
        'id_mitra',
        'rating',
        'komentar',
        'balasan_penjual',
        'tag',
        'foto',
        'tampilkan_nama',
    ];

    protected $casts = [
        'id_pesanan'     => 'integer',
        'id_pengguna'    => 'integer',
        'id_mitra'       => 'integer',
        'rating'         => 'integer',
        'tag'            => 'array',
        'tampilkan_nama' => 'boolean',
    ];

    public function pesanan()
    {
        return $this->belongsTo(Pesanan::class, 'id_pesanan');
    }

    public function pengguna()
    {
        return $this->belongsTo(User::class, 'id_pengguna');
    }

    public function mitra()
    {
        return $this->belongsTo(Mitra::class, 'id_mitra', 'id_mitra');
    }

    /**
     * Samarkan nama di server: huruf pertama dan terakhir tiap kata dipertahankan,
     * bagian tengah diganti bintang. Nama 1-2 huruf tetap disamarkan aman.
     */
    public static function samarkanNama(?string $nama): string
    {
        $bersih = trim(preg_replace('/\s+/', ' ', (string) $nama));
        if ($bersih === '') {
            return 'P*******n';
        }

        $kataList = explode(' ', $bersih);
        $hasil = [];

        foreach ($kataList as $kata) {
            $panjang = mb_strlen($kata, 'UTF-8');
            if ($panjang <= 1) {
                $hasil[] = '*';
            } elseif ($panjang === 2) {
                $hasil[] = mb_substr($kata, 0, 1, 'UTF-8') . '*';
            } else {
                $awal = mb_substr($kata, 0, 1, 'UTF-8');
                $akhir = mb_substr($kata, -1, 1, 'UTF-8');
                $hasil[] = $awal . str_repeat('*', $panjang - 2) . $akhir;
            }
        }

        return implode(' ', $hasil);
    }

    public function getFotoUrlAttribute(): ?string
    {
        if (empty($this->foto)) {
            return null;
        }

        $foto = trim($this->foto);
        if (str_starts_with($foto, 'http://') || str_starts_with($foto, 'https://')) {
            return $foto;
        }

        $path = ltrim($foto, '/');
        if (str_starts_with($path, 'storage/')) {
            $path = substr($path, 8);
        }

        try {
            $root = request()->root();
            if (!empty($root)) {
                return rtrim($root, '/') . '/api/foto/' . $path;
            }
        } catch (\Throwable $e) {
        }

        return url('api/foto/' . $path);
    }

    /**
     * Hitung rata-rata bintang (1 desimal) dan jumlah ulasan per id_mitra dalam satu query.
     *
     * @param  array<int>  $idMitraList
     * @return array<int, array{rata_rata: float, jumlah: int}>
     */
    public static function ringkasanPerMitra(array $idMitraList): array
    {
        $ids = array_values(array_unique(array_filter(array_map('intval', $idMitraList), fn (int $id) => $id > 0)));
        if ($ids === []) {
            return [];
        }

        $rows = self::query()
            ->select('id_mitra', DB::raw('AVG(rating) as rata_rata'), DB::raw('COUNT(*) as jumlah'))
            ->whereIn('id_mitra', $ids)
            ->groupBy('id_mitra')
            ->get();

        $hasil = [];
        foreach ($rows as $row) {
            $jumlah = (int) $row->jumlah;
            $hasil[(int) $row->id_mitra] = [
                'rata_rata' => $jumlah > 0 ? round((float) $row->rata_rata, 1) : 0.0,
                'jumlah'    => $jumlah,
            ];
        }

        return $hasil;
    }

    public function toApi(): array
    {
        $namaAsli = trim((string) ($this->pengguna?->name ?? ''));
        if ($namaAsli === '') {
            $namaAsli = 'Pelanggan LastBite';
        }

        // PRIVASI: Jika tampilkan_nama = false, nama asli tidak pernah dikirim.
        $namaTampil = $this->tampilkan_nama
            ? $namaAsli
            : self::samarkanNama($namaAsli);

        $t = $this->created_at
            ? $this->created_at->copy()->timezone('Asia/Jakarta')
            : now('Asia/Jakarta');

        $pesananApi = $this->pesanan?->toApi();
        $namaProduk = $this->pesanan?->getRawOriginal('produk')
            ?: $this->pesanan?->getRelationValue('produk')?->nama;

        return [
            'id'              => $this->id,
            'id_pesanan'      => $this->id_pesanan,
            'kode_pesanan'    => $this->pesanan?->kode,
            'id_mitra'        => $this->id_mitra,
            'nama_toko'       => $this->mitra?->nama_usaha ?? $this->pesanan?->penjual,
            'nama_produk'     => $namaProduk,
            'qty'             => $this->pesanan?->qty ?? 1,
            'gambar_produk'   => $pesananApi['gambar'] ?? null,
            'rating'          => (int) $this->rating,
            'komentar'        => $this->komentar,
            'balasan_penjual' => $this->balasan_penjual,
            'tag'             => $this->tag ?? [],
            'foto'            => $this->foto_url,
            'tampilkan_nama'  => (bool) $this->tampilkan_nama,
            'nama_pembeli'    => $namaTampil,
            'inisial'         => mb_strtoupper(mb_substr($namaTampil, 0, 1, 'UTF-8'), 'UTF-8'),
            'tanggal'         => $t->locale('id')->translatedFormat('d M Y'),
            'jam'             => $t->format('H.i') . ' WIB',
            'created_at'      => $this->created_at?->toIso8601String(),
        ];
    }
}
