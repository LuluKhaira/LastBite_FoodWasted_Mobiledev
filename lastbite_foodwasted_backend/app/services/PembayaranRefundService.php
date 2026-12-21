<?php

namespace App\Services;

use App\Models\Pesanan;
use Illuminate\Support\Facades\Log;
use Midtrans\Config;
use Midtrans\Transaction;

class PembayaranRefundService
{
    /**
     * Memproses refund penuh melalui Midtrans jika pesanan lunas & punya midtrans_order_id.
     * Jika API refund gagal, status_bayar tetap dipertahankan agar dapat dicoba ulang oleh command.
     */
    public static function refundPenuh(Pesanan $pesanan, string $alasan = 'Dibatalkan'): bool
    {
        if ($pesanan->status_bayar !== 'lunas' || (int) $pesanan->total <= 0) {
            return true;
        }

        if (empty($pesanan->midtrans_order_id)) {
            $pesanan->status_bayar = 'refund';
            $pesanan->save();
            return true;
        }

        Config::$serverKey    = config('services.midtrans.server_key');
        Config::$isProduction = (bool) config('services.midtrans.is_production');
        Config::$isSanitized  = true;
        Config::$is3ds        = true;

        try {
            Transaction::refund($pesanan->midtrans_order_id, [
                'amount' => (int) $pesanan->total,
                'reason' => $alasan,
            ]);

            $pesanan->status_bayar = 'refund';
            $pesanan->save();

            Log::info("Refund penuh berhasil untuk pesanan {$pesanan->kode} ({$alasan}).");
            return true;
        } catch (\Throwable $e) {
            Log::error("Gagal memanggil Midtrans refund untuk pesanan {$pesanan->kode}: " . $e->getMessage());
            return false;
        }
    }
}
