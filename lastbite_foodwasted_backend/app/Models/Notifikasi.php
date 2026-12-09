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
            default                 => 'Peringatan',
        };
    }

    public function toApi(): array
    {
        $t = $this->created_at
            ? $this->created_at->copy()->timezone('Asia/Jakarta')
            : now('Asia/Jakarta');

        return [
            'id'                   => $this->id,
            'penerima_tipe'        => $this->penerima_tipe,
            'judul'                => $this->judul,
            'pesan'                => $this->pesan,
            'jenis'                => $this->jenis,
            'jenis_label'          => self::labelJenis($this->jenis),
            'is_peringatan'        => (bool) $this->is_peringatan,
            'menambah_pelanggaran' => (bool) $this->menambah_pelanggaran,
            'sudah_dibaca'         => $this->dibaca_pada !== null,
            'tanggal'              => $t->locale('id')->translatedFormat('d M Y'),
            'jam'                  => $t->format('H.i') . ' WIB',
            'created_at'           => $this->created_at?->toIso8601String(),
        ];
    }
}
