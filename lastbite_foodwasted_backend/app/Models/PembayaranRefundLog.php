<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class PembayaranRefundLog extends Model
{
    protected $table = 'pembayaran_refund_logs';

    public const STATUS_PENDING_RETRY = 'pending_retry';
    public const STATUS_BERHASIL      = 'berhasil';
    public const STATUS_MANUAL        = 'manual';

    protected $fillable = [
        'pesanan_id',
        'midtrans_order_id',
        'refund_key',
        'metode',
        'nominal',
        'status',
        'jumlah_percobaan',
        'pesan_error',
        'terakhir_dicoba_at',
        'percobaan_berikutnya_at',
    ];

    protected $casts = [
        'pesanan_id'              => 'integer',
        'nominal'                 => 'integer',
        'jumlah_percobaan'        => 'integer',
        'terakhir_dicoba_at'      => 'datetime',
        'percobaan_berikutnya_at' => 'datetime',
    ];

    public function pesanan()
    {
        return $this->belongsTo(Pesanan::class, 'pesanan_id');
    }
}
