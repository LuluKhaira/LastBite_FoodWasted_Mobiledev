<?php

namespace App\Services;

use Midtrans\Config;
use Midtrans\Transaction;

/**
 * Wrapper tipis untuk Midtrans Transaction API agar mudah di-mock di unit/feature test.
 */
class MidtransGateway
{
    public function refund(string $orderId, array $params): mixed
    {
        $this->konfigurasi();

        return Transaction::refund($orderId, $params);
    }

    public function status(string $orderId): mixed
    {
        $this->konfigurasi();

        return Transaction::status($orderId);
    }

    private function konfigurasi(): void
    {
        Config::$serverKey    = config('services.midtrans.server_key');
        Config::$isProduction = (bool) config('services.midtrans.is_production');
        Config::$isSanitized  = true;
        Config::$is3ds        = true;
        Config::$curlOptions  = [
            CURLOPT_CONNECTTIMEOUT => 4,
            CURLOPT_TIMEOUT        => 6,
            CURLOPT_HTTPHEADER     => ['Accept: application/json'],
        ];
    }
}
