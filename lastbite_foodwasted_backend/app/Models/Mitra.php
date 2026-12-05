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
    protected $hidden = ['password', 'otp'];

    protected $fillable = [
        'nama_usaha',
        'no_whatsapp',
        'otp',
        'alamat',
        'latitude',
        'longitude',
        'lokasi_diperbarui_pada',
        'foto_ktp',
        'foto_npwp',
        'sertifikat_halal',
        'no_rekening',
        'status_verifikasi',
        'saldo',
    ];

    protected $casts = [
        'latitude'               => 'float',
        'longitude'              => 'float',
        'status_buka'            => 'boolean',
        'lokasi_diperbarui_pada' => 'datetime',
    ];

    public function pesanan()
    {
        return $this->hasMany(Pesanan::class, 'id_mitra', 'id_mitra');
    }

    public function produks()
    {
        return $this->hasMany(Produk::class, 'id_mitra', 'id_mitra');
    }
}
