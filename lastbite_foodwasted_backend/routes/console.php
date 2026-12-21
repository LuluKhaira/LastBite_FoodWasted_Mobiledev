<?php

use Illuminate\Foundation\Inspiring;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Schedule;

Artisan::command('inspire', function () {
    $this->comment(Inspiring::quote());
})->purpose('Display an inspiring quote');

// Alihkan produk kadaluarsa tiap 10 menit.
Schedule::command('produk:alihkan-expired')
    ->everyTenMinutes()
    ->withoutOverlapping()
    ->runInBackground();

// Tandai pesanan tidak diambil & proses blokir pelanggan tiap 5 menit.
Schedule::command('pesanan:cek-tidak-diambil')
    ->everyFiveMinutes()
    ->withoutOverlapping();

// Tandai pesanan belum dibayar yang melewati expiry Midtrans dan kembalikan stok tiap menit.
Schedule::command('pesanan:cek-bayar-expired')
    ->everyMinute()
    ->withoutOverlapping();

// Batalkan otomatis pesanan menunggu lewat batas_respons dan diproses lewat batas siap tiap menit.
Schedule::command('pesanan:proses-kedaluwarsa')
    ->everyMinute()
    ->withoutOverlapping();