<?php

namespace App\Console\Commands;

use App\Http\Controllers\Api\PembayaranController;
use App\Models\Pesanan;
use Illuminate\Console\Command;

class CekPembayaranKedaluwarsa extends Command
{
    protected $signature = 'pesanan:cek-bayar-expired';
    protected $description = 'Menandai pesanan yang melewati batas waktu pembayaran Midtrans sebagai kedaluwarsa dan mengembalikan stok';

    public function handle(): int
    {
        $jumlah = 0;

        Pesanan::where('status', 'menunggu')
            ->whereIn('status_bayar', ['belum', 'menunggu'])
            ->whereNotNull('bayar_kedaluwarsa_at')
            ->where('bayar_kedaluwarsa_at', '<=', now())
            ->orderBy('id')
            ->chunkById(50, function ($daftar) use (&$jumlah) {
                foreach ($daftar as $pesanan) {
                    $hasil = PembayaranController::sinkronkanStatus($pesanan);
                    if ($hasil->status_bayar === 'kedaluwarsa') {
                        $jumlah++;
                    }
                }
            });

        $this->info("Pesanan pembayaran kedaluwarsa diproses: {$jumlah}");

        return self::SUCCESS;
    }
}
