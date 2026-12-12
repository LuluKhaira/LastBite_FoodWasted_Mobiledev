<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Notifikasi extends Model
{
    protected $table = 'notifikasis';

    protected $fillable = [
        'penerima_tipe',
        'penerima_id',
        'judul',
        'pesan',
        'jenis',
        'is_peringatan',
        'menambah_pelanggaran',
        'referensi_tipe',
        'referensi_id',
        'dibaca_pada',
    ];

    protected $casts = [
        'penerima_id'          => 'integer',
        'is_peringatan'        => 'boolean',
        'menambah_pelanggaran' => 'boolean',
        'referensi_id'         => 'integer',
        'dibaca_pada'          => 'datetime',
    ];

    public static function labelJenis(?string $jenis): string
    {
        return match ($jenis) {
            'gambar_kurang_bagus'   => 'Gambar kurang bagus',
            'gambar_tidak_pantas'   => 'Gambar tidak pantas',
            'nonaktif_akun'         => 'Akun dinonaktifkan',
            'pesanan_tidak_diambil' => 'Pesanan tidak diambil',
            'blokir_akun'           => 'Akun diistirahatkan',
            'pesanan_baru'          => 'Pesanan baru',
            'pesanan_siap'          => 'Pesanan siap diambil',
            'pesanan_selesai'       => 'Pesanan selesai',
            'pesanan_dibatalkan'    => 'Pesanan dibatalkan',
            'pesanan_ditolak'       => 'Pesanan ditolak',
            'stok_menipis'          => 'Stok hampir habis',
            'produk_tayang'         => 'Produk mulai tayang',
            'jam_tutup'             => 'Pengingat jam tutup',
            default                 => 'Informasi',
        };
    }

    /**
     * Kirim notifikasi ke mitra dengan menghormati preferensi pengaturan_notifikasi mitra.
     */
    public static function kirimKeMitra(
        ?int $idMitra,
        string $kunciPengaturan,
        string $judul,
        string $pesan,
        string $jenis,
        ?string $referensiTipe = null,
        ?int $referensiId = null
    ): ?self {
        if (! $idMitra || ! \Illuminate\Support\Facades\Schema::hasTable('notifikasis')) {
            return null;
        }

        $mitra = Mitra::find($idMitra);
        if (! $mitra || ! $mitra->bolehTerimaNotifikasi($kunciPengaturan)) {
            return null;
        }

        return self::create([
            'penerima_tipe'  => 'mitra',
            'penerima_id'    => $mitra->id_mitra,
            'judul'          => $judul,
            'pesan'          => $pesan,
            'jenis'          => $jenis,
            'is_peringatan'  => false,
            'referensi_tipe' => $referensiTipe,
            'referensi_id'   => $referensiId,
        ]);
    }

    public function kategoriIkon(): string
    {
        if ($this->is_peringatan || in_array($this->jenis, [
            'gambar_kurang_bagus',
            'gambar_tidak_pantas',
            'nonaktif_akun',
            'pesanan_tidak_diambil',
            'blokir_akun',
        ], true)) {
            return 'peringatan';
        }

        if (str_starts_with((string) $this->jenis, 'pesanan_')) {
            return 'pesanan';
        }

        return 'info';
    }

    public function toApi(): array
    {
        $t = $this->created_at
            ? $this->created_at->copy()->timezone('Asia/Jakarta')
            : now('Asia/Jakarta');
        $sekarang = now('Asia/Jakarta');

        if ($t->isSameDay($sekarang)) {
            $grupWaktu = 'Hari ini';
        } elseif ($t->isSameDay($sekarang->copy()->subDay())) {
            $grupWaktu = 'Kemarin';
        } else {
            $grupWaktu = 'Sebelumnya';
        }

        $selisihMenit = (int) $t->diffInMinutes($sekarang);
        if ($selisihMenit < 1) {
            $waktuRelatif = 'Baru saja';
        } elseif ($selisihMenit < 60) {
            $waktuRelatif = $selisihMenit . ' menit lalu';
        } elseif ($t->diffInHours($sekarang) < 24 && $t->isSameDay($sekarang)) {
            $waktuRelatif = (int) $t->diffInHours($sekarang) . ' jam lalu';
        } elseif ($t->isSameDay($sekarang->copy()->subDay())) {
            $waktuRelatif = 'Kemarin, ' . $t->format('H.i');
        } else {
            $waktuRelatif = $t->locale('id')->translatedFormat('d M Y');
        }

        return [
            'id'                   => $this->id,
            'penerima_tipe'        => $this->penerima_tipe,
            'judul'                => $this->judul,
            'pesan'                => $this->pesan,
            'jenis'                => $this->jenis,
            'jenis_label'          => self::labelJenis($this->jenis),
            'kategori_ikon'        => $this->kategoriIkon(),
            'is_peringatan'        => (bool) $this->is_peringatan,
            'menambah_pelanggaran' => (bool) $this->menambah_pelanggaran,
            'sudah_dibaca'         => $this->dibaca_pada !== null,
            'grup_waktu'           => $grupWaktu,
            'waktu_relatif'        => $waktuRelatif,
            'tanggal'              => $t->locale('id')->translatedFormat('d M Y'),
            'jam'                  => $t->format('H.i') . ' WIB',
            'created_at'           => $this->created_at?->toIso8601String(),
        ];
    }
}
