<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Laravel\Sanctum\HasApiTokens;

class Mitra extends Model
{
    use HasFactory;
    use HasApiTokens;

    protected $table = 'mitras';
    protected $primaryKey = 'id_mitra';
    protected $hidden = ['password', 'pin', 'otp'];

    protected $fillable = [
        'nama_usaha',
        'inisial',
        'foto_profil',
        'no_whatsapp',
        'otp',
        'password',
        'pin',
        'alamat',
        'deskripsi',
        'latitude',
        'longitude',
        'lokasi_diperbarui_pada',
        'foto_ktp',
        'foto_npwp',
        'sertifikat_halal',
        'no_rekening',
        'status_verifikasi',
        'jumlah_peringatan',
        'dinonaktifkan_sampai',
        'saldo',
        'pengaturan_notifikasi',
    ];

    protected $casts = [
        'latitude'               => 'float',
        'longitude'              => 'float',
        'status_buka'            => 'boolean',
        'jumlah_peringatan'      => 'integer',
        'dinonaktifkan_sampai'   => 'datetime',
        'lokasi_diperbarui_pada' => 'datetime',
        'pengaturan_notifikasi'  => 'array',
    ];

    public static function defaultPengaturanNotifikasi(): array
    {
        return [
            'pesanan_baru'    => true,
            'pesanan_diambil' => true,
            'pesanan_batal'   => true,
            'stok_menipis'    => true,
            'produk_tayang'   => true,
            'jam_tutup'       => false,
        ];
    }

    public function pengaturanNotifikasiLengkap(): array
    {
        $saved = $this->pengaturan_notifikasi;
        if (is_string($saved)) {
            $saved = json_decode($saved, true);
        }
        $defaults = self::defaultPengaturanNotifikasi();
        if (! is_array($saved)) {
            return $defaults;
        }
        foreach ($defaults as $k => $v) {
            if (array_key_exists($k, $saved)) {
                $defaults[$k] = (bool) $saved[$k];
            }
        }
        return $defaults;
    }

    public function bolehTerimaNotifikasi(string $kunci): bool
    {
        $semua = $this->pengaturanNotifikasiLengkap();
        return $semua[$kunci] ?? true;
    }

    public function pesanan()
    {
        return $this->hasMany(Pesanan::class, 'id_mitra', 'id_mitra');
    }

    public function produks()
    {
        return $this->hasMany(Produk::class, 'id_mitra', 'id_mitra');
    }

    public static function resolveFotoProfilUrl(?string $raw, ?string $root = null): ?string
    {
        if (! $raw) {
            return null;
        }
        $path = ltrim(trim($raw), '/');
        if ($path === '') {
            return null;
        }
        if (str_starts_with($path, 'http://') || str_starts_with($path, 'https://')) {
            return $path;
        }
        if (str_starts_with($path, 'storage/')) {
            $path = substr($path, 8);
        }
        $base = $root ? rtrim($root, '/') : rtrim(request()?->root() ?: url('/'), '/');
        return $base . '/api/foto/' . $path;
    }

    public function fotoProfilUrl(?string $root = null): ?string
    {
        return self::resolveFotoProfilUrl($this->foto_profil ?? null, $root);
    }
}
