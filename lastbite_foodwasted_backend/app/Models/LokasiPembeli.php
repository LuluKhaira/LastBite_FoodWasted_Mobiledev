<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class LokasiPembeli extends Model
{
    protected $table = 'lokasi_pembeli';

    protected $fillable = [
        'pesanan_id',
        'latitude',
        'longitude',
        'berbagi_lokasi',
        'diperbarui_pada',
    ];

    protected $casts = [
        'pesanan_id'      => 'integer',
        'latitude'        => 'float',
        'longitude'       => 'float',
        'berbagi_lokasi'  => 'boolean',
        'diperbarui_pada' => 'datetime',
    ];

    public function pesanan()
    {
        return $this->belongsTo(Pesanan::class, 'pesanan_id');
    }
}
