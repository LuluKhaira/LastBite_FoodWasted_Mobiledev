<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Pesanan;
use App\Services\PembatalanPesananService;
use App\Services\PembayaranRefundService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Midtrans\Config;
use Midtrans\Snap;
use Midtrans\Transaction;

class PembayaranController extends Controller
{
    public static function konfigurasiMidtrans(): void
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

    private function milik(Request $request, string $kode): Pesanan
    {
        return Pesanan::where('kode', $kode)
            ->where('user_id', $request->user()->id)
            ->firstOrFail();
    }

    /** POST /api/pesanan/{kode}/bayar */
    public function buat(Request $request, string $kode): JsonResponse
    {
        self::konfigurasiMidtrans();
        $pesanan = $this->milik($request, $kode);

        if ($pesanan->status_bayar === 'lunas') {
            return response()->json(['message' => 'Pesanan ini sudah dibayar.'], 422);
        }
        if (in_array($pesanan->status, ['dibatalkan', 'ditolak', 'tidak_diambil', 'selesai', 'diproses', 'siap'], true) || $pesanan->status_bayar === 'kedaluwarsa') {
            return response()->json(['message' => 'Pesanan ini sudah kedaluwarsa atau dibatalkan.'], 422);
        }

        $total = ($pesanan->qty * $pesanan->harga_satuan) + $pesanan->biaya_layanan;
        if ((int) $pesanan->total !== (int) $total) {
            $pesanan->total = $total;
            $pesanan->save();
        }
        if ($total <= 0) {
            $pesanan->status_bayar = 'lunas';
            if ($pesanan->batas_respons === null) {
                $pesanan->batas_respons = now('Asia/Jakarta')->addMinutes((int) config('pesanan.batas_respons_menit', 15));
            }
            $pesanan->save();
            return response()->json(['message' => 'Pesanan gratis, tidak perlu pembayaran.'], 200);
        }

        // order_id harus unik tiap kali membuat transaksi baru
        $orderId     = $pesanan->kode . '-' . time();
        $expiryMenit = max(1, (int) config('services.midtrans.expiry_minutes', 15));
        $mulai       = now('Asia/Jakarta');
        $kedaluwarsa = $mulai->copy()->addMinutes($expiryMenit);

        try {
            $snap = Snap::createTransaction([
                'transaction_details' => [
                    'order_id'     => $orderId,
                    'gross_amount' => (int) $total,
                ],
                'item_details' => [[
                    'id'       => (string) ($pesanan->produk_id ?? $pesanan->id),
                    'price'    => (int) $pesanan->harga_satuan,
                    'quantity' => (int) $pesanan->qty,
                    'name'     => mb_substr((string) $pesanan->produk, 0, 50),
                ], [
                    'id'       => 'biaya-layanan',
                    'price'    => (int) $pesanan->biaya_layanan,
                    'quantity' => 1,
                    'name'     => 'Biaya Layanan',
                ]],
                'customer_details' => [
                    'first_name' => $request->user()->name,
                    'email'      => $request->user()->email ?: (($request->user()->nama_pengguna ?: $request->user()->no_hp ?: 'pelanggan' . $request->user()->id) . '@lastbite.local'),
                    'phone'      => $request->user()->no_hp ?: '',
                ],
                'expiry' => [
                    'start_time' => $mulai->format('Y-m-d H:i:s O'),
                    'unit'       => 'minute',
                    'duration'   => $expiryMenit,
                ],
            ]);
        } catch (\Throwable $e) {
            Log::error('Midtrans createTransaction gagal: ' . $e->getMessage());
            return response()->json([
                'message' => 'Gagal membuat pembayaran: ' . $e->getMessage(),
            ], 500);
        }

        $pesanan->midtrans_order_id    = $orderId;
        $pesanan->status_bayar         = 'menunggu';
        $pesanan->bayar_kedaluwarsa_at = $kedaluwarsa;
        $pesanan->snap_redirect_url    = $snap->redirect_url;
        $pesanan->save();

        return response()->json([
            'redirect_url'         => $snap->redirect_url,
            'token'                => $snap->token,
            'bayar_kedaluwarsa_at' => $kedaluwarsa->toIso8601String(),
            'expiry_minutes'       => $expiryMenit,
        ]);
    }

    /** GET /api/pesanan/{kode}/cek-bayar */
    public function cek(Request $request, string $kode): JsonResponse
    {
        $pesanan = $this->milik($request, $kode);
        $pesanan = self::sinkronkanStatus($pesanan);

        return response()->json([
            'status_bayar' => $pesanan->status_bayar,
            'status'       => $pesanan->status,
            'data'         => $pesanan->fresh(['mitra', 'produk', 'user', 'ulasan'])->toApi(),
        ]);
    }

    /** POST /api/midtrans/webhook */
    public function webhook(Request $request): JsonResponse
    {
        self::konfigurasiMidtrans();
        $payload = $request->all();
        Log::info('Midtrans Webhook Received: ', $payload);

        $orderId           = $payload['order_id'] ?? null;
        $statusCode        = $payload['status_code'] ?? null;
        $grossAmount       = $payload['gross_amount'] ?? null;
        $signatureKey      = $payload['signature_key'] ?? null;
        $transactionStatus = $payload['transaction_status'] ?? null;
        $fraudStatus       = $payload['fraud_status'] ?? null;
        $paymentType       = $payload['payment_type'] ?? null;

        if (! $orderId) {
            return response()->json(['message' => 'Missing order_id'], 400);
        }

        // Verifikasi signature key
        $serverKey = config('services.midtrans.server_key');
        if ($signatureKey && $serverKey && $statusCode && $grossAmount) {
            $expectedSignature = hash('sha512', $orderId . $statusCode . $grossAmount . $serverKey);
            if ($signatureKey !== $expectedSignature) {
                Log::warning('Midtrans Webhook: Invalid signature', [
                    'received' => $signatureKey,
                    'expected' => $expectedSignature,
                ]);
                return response()->json(['message' => 'Invalid signature'], 403);
            }
        }

        // Cari pesanan dari midtrans_order_id atau kode pesanan
        $pesanan = Pesanan::where('midtrans_order_id', $orderId)
            ->orWhere('kode', $orderId)
            ->orWhere('kode', explode('-', $orderId)[0] ?? '')
            ->first();

        if (! $pesanan) {
            return response()->json(['message' => 'Pesanan tidak ditemukan'], 404);
        }

        self::terapkanStatusMidtrans($pesanan, $transactionStatus, $fraudStatus, $paymentType);

        return response()->json([
            'status'  => 'success',
            'message' => 'Webhook processed successfully',
            'data'    => $pesanan->fresh(['mitra', 'produk', 'user', 'ulasan'])->toApi(),
        ]);
    }

    /**
     * Memeriksa tabel pesanan (diperbarui webhook) terlebih dahulu, lalu
     * memanggil Midtrans Status API sebagai cadangan bila masih menunggu.
     */
    public static function sinkronkanStatus(Pesanan $pesanan): Pesanan
    {
        if (in_array($pesanan->status_bayar, ['lunas', 'kedaluwarsa', 'gagal', 'refund'], true)) {
            return $pesanan;
        }

        if ($pesanan->midtrans_order_id) {
            self::konfigurasiMidtrans();
            try {
                $ts = Transaction::status($pesanan->midtrans_order_id);
                self::terapkanStatusMidtrans(
                    $pesanan,
                    $ts->transaction_status ?? null,
                    $ts->fraud_status ?? null,
                    $ts->payment_type ?? null
                );
            } catch (\Throwable $e) {
                Log::info("Cek bayar Midtrans ({$pesanan->kode}): " . $e->getMessage());
            }
        }

        $segar = $pesanan->fresh();
        if (
            $segar
            && in_array($segar->status_bayar, ['belum', 'menunggu'], true)
            && $segar->bayar_kedaluwarsa_at
            && now()->greaterThanOrEqualTo($segar->bayar_kedaluwarsa_at)
        ) {
            self::batalkanDanKembalikanStok($segar, 'kedaluwarsa');
            $segar = $segar->fresh();
        }

        return $segar ?: $pesanan;
    }

    /** Memetakan status transaksi Midtrans ke status aplikasi secara atomik. */
    public static function terapkanStatusMidtrans(
        Pesanan $pesanan,
        ?string $transactionStatus,
        ?string $fraudStatus,
        ?string $paymentType
    ): void {
        if ($paymentType) {
            $pesanan->metode = strtoupper($paymentType);
            $pesanan->save();
        }

        if ($transactionStatus === 'settlement' || ($transactionStatus === 'capture' && $fraudStatus === 'accept')) {
            $perluRefundTerlambat = DB::transaction(function () use ($pesanan, $paymentType) {
                $locked = Pesanan::where('id', $pesanan->id)->lockForUpdate()->first();
                if (! $locked) {
                    return false;
                }
                if ($paymentType) {
                    $locked->metode = strtoupper($paymentType);
                }

                // Revisi 5: jika pembayaran sukses masuk setelah pesanan dibatalkan/ditolak/kedaluwarsa,
                // status TIDAK boleh aktif lagi dan dana langsung masuk alur refund.
                $sudahDibatalkan = in_array($locked->status, ['dibatalkan', 'ditolak', 'tidak_diambil'], true)
                    || $locked->status_bayar === 'kedaluwarsa';

                if ($sudahDibatalkan) {
                    if (! in_array($locked->status_bayar, ['refund'], true)) {
                        $locked->status_bayar = 'lunas';
                    }
                    if (! in_array($locked->refund_status, ['berhasil', 'gagal_manual'], true)) {
                        $locked->refund_status = 'menunggu';
                    }
                    if (empty($locked->refund_key)) {
                        $locked->refund_key = 'refund-' . ($locked->kode ?: $locked->id);
                    }
                    $locked->save();

                    return $locked->refund_status === 'menunggu' && (int) $locked->total > 0;
                }

                $locked->status_bayar = 'lunas';
                if ($locked->batas_respons === null) {
                    $locked->batas_respons = now('Asia/Jakarta')->addMinutes((int) config('pesanan.batas_respons_menit', 15));
                }
                $locked->save();

                return false;
            });

            if ($perluRefundTerlambat) {
                $segar = $pesanan->fresh();
                if ($segar) {
                    PembayaranRefundService::prosesRefundPesanan(
                        $segar,
                        'Pembayaran masuk setelah pesanan dibatalkan'
                    );
                }
                Log::warning("Pembayaran {$pesanan->kode} masuk setelah pesanan dibatalkan -> masuk alur refund.");
            } else {
                Log::info("Pesanan {$pesanan->kode} {$transactionStatus} -> Lunas.");
            }

            return;
        }

        if ($transactionStatus === 'expire') {
            self::batalkanDanKembalikanStok($pesanan, 'kedaluwarsa');
            return;
        }

        if (in_array($transactionStatus, ['cancel', 'deny'], true)) {
            self::batalkanDanKembalikanStok($pesanan, 'gagal');
            return;
        }

        if (in_array($transactionStatus, ['refund', 'partial_refund'], true)) {
            DB::transaction(function () use ($pesanan) {
                $locked = Pesanan::where('id', $pesanan->id)->lockForUpdate()->first();
                if (! $locked) {
                    return;
                }
                $locked->status_bayar = 'refund';
                $locked->status       = 'dibatalkan';
                $locked->save();
            });
            return;
        }

        if (! in_array($pesanan->status_bayar, ['lunas', 'kedaluwarsa', 'gagal', 'refund'], true)) {
            $pesanan->status_bayar = 'menunggu';
            $pesanan->save();
        }
    }

    /** Menandai pesanan batal/kedaluwarsa dan mengembalikan stok produk maksimal satu kali. */
    public static function batalkanDanKembalikanStok(Pesanan $pesanan, string $statusBayarBaru): void
    {
        DB::transaction(function () use ($pesanan, $statusBayarBaru) {
            $locked = Pesanan::where('id', $pesanan->id)->lockForUpdate()->first();
            if (! $locked || in_array($locked->status_bayar, ['lunas', 'refund'], true)) {
                return;
            }
            if (in_array($locked->status, ['menunggu', 'dibatalkan'], true)) {
                if (PembatalanPesananService::kembalikanStokIdempoten($locked)) {
                    Log::info("Pesanan {$locked->kode} ({$statusBayarBaru}): stok produk #{$locked->produk_id} dikembalikan (+{$locked->qty}).");
                }
            }
            $locked->status_bayar = $statusBayarBaru;
            if ($locked->status === 'menunggu') {
                $locked->status          = 'dibatalkan';
                $locked->sumber_batal    = $locked->sumber_batal ?: PembatalanPesananService::SUMBER_SISTEM;
                $locked->dibatalkan_pada = $locked->dibatalkan_pada ?: now('Asia/Jakarta');
                $locked->alasan_batal    = $locked->alasan_batal ?: ($statusBayarBaru === 'kedaluwarsa' ? 'pembayaran kedaluwarsa' : 'pembayaran gagal');
                $locked->refund_status   = $locked->refund_status ?: 'tidak_perlu';
            }
            $locked->save();
        });
    }
}
