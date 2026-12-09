<?php

namespace App\Console\Commands;

use App\Services\ModerasiService;
use Illuminate\Console\Command;

class CekPesananTidakDiambil extends Command
{
    protected $signature = 'pesanan:cek-tidak-diambil';

    protected $description = 'Tandai pesanan siap ambil yang melewati batas_ambil sebagai tidak diambil dan beri peringatan pelanggan';

    public function handle(): int
    {
        $jumlah = ModerasiService::prosesPesananTidakDiambilKedaluwarsa();
        $this->info("Selesai memeriksa pesanan kedaluwarsa. Ditandai tidak diambil: {$jumlah}");

        return self::SUCCESS;
    }
}
