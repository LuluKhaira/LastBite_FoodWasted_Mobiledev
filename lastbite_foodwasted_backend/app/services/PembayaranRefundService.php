<?php

namespace App\Services;

use App\Models\PembayaranRefundLog;
use App\Models\Pesanan;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;

class PembayaranRefundService
{
    public const MAKS_PERCOBAAN = 5;

    /** Metode pembayaran yang didukung oleh Midtrans Direct Refund API (/v2/{id}/refund). */
    public const METODE_MENDUKUNG_REFUND = [
        'CREDIT_CARD',
        'GOPAY',
        'SHOPEEPAY',
        'QRIS',
        'KREDIVO',
        'AKULAKU',
    ];

    public static function apakahMetodeMendukungRefundOtomatis(?string $metode): bool
    {
        $norm = strtoupper(trim((string) $metode));
        if ($norm === '') {
            return false;
        }

        return in_array($norm, self::METODE_MENDUKUNG_REFUND, true);
    }

    /**
     * Dipanggil di luar transaksi database agar kegagalan Midtrans tidak membatalkan
     * status pembatalan maupun pengembalian stok.
     *
     * @return array{status: string, pesan: string}
     */
    public static function prosesRefundPesanan(Pesanan $pesanan, string $alasan = 'Dibatalkan'): array
    {
        if ((int) $pesanan->total <= 0 || $pesanan->skema_harga === 'sedekah') {
            Pesanan::where('id', $pesanan->id)
                ->whereNull('refund_status')
                ->update(['refund_status' => 'tidak_perlu']);

            return ['status' => 'tidak_perlu', 'pesan' => 'Pesanan gratis tidak memerlukan refund.'];
        }

        if ($pesanan->status_bayar === 'refund' || $pesanan->refund_status === 'berhasil') {
            return ['status' => 'berhasil', 'pesan' => 'Pengembalian dana penuh telah diproses.'];
        }

        if ($pesanan->status_bayar !== 'lunas') {
            Pesanan::where('id', $pesanan->id)
                ->whereIn('refund_status', ['menunggu', ''])
                ->update(['refund_status' => 'tidak_perlu']);

            return ['status' => 'tidak_perlu', 'pesan' => 'Pesanan belum dibayar sehingga tidak ada refund.'];
        }

        $lock = Cache::lock("refund:pesanan:{$pesanan->id}", 60);
        if (! $lock->get()) {
            return ['status' => 'terkunci', 'pesan' => 'Pengembalian dana sedang diproses worker lain.'];
        }

        try {
            $klaim = DB::transaction(function () use ($pesanan) {
                $locked = Pesanan::where('id', $pesanan->id)->lockForUpdate()->first();
                if (! $locked) {
                    return ['lanjut' => false, 'status' => 'tidak_perlu'];
                }

                if ($locked->status_bayar === 'refund' || $locked->refund_status === 'berhasil') {
                    return ['lanjut' => false, 'status' => 'berhasil'];
                }

                if ($locked->refund_status === 'gagal_manual') {
                    return ['lanjut' => false, 'status' => 'manual'];
                }

                if ($locked->status_bayar !== 'lunas' || (int) $locked->total <= 0) {
                    $locked->refund_status = 'tidak_perlu';
                    $locked->save();
                    return ['lanjut' => false, 'status' => 'tidak_perlu'];
                }

                $sedangDiprosesBaru = $locked->refund_status === 'sedang_diproses'
                    && $locked->refund_diproses_pada
                    && $locked->refund_diproses_pada->greaterThan(now('Asia/Jakarta')->subMinutes(5));

                if ($sedangDiprosesBaru) {
                    return ['lanjut' => false, 'status' => 'terkunci'];
                }

                if (empty($locked->refund_key)) {
                    $locked->refund_key = 'refund-' . ($locked->kode ?: $locked->id);
                }

                $locked->refund_status        = 'sedang_diproses';
                $locked->refund_diproses_pada = now('Asia/Jakarta');
                $locked->save();

                return ['lanjut' => true, 'pesanan' => $locked];
            });

            if (! $klaim['lanjut']) {
                return [
                    'status' => $klaim['status'],
                    'pesan'  => $klaim['status'] === 'manual'
                        ? 'Pengembalian dana diproses manual.'
                        : 'Pengembalian dana sudah atau sedang diproses.',
                ];
            }

            /** @var Pesanan $locked */
            $locked = $klaim['pesanan'];
            $metode = strtoupper(trim((string) $locked->metode));

            // Revisi 1: metode yang tidak didukung Midtrans Refund API (mis. Virtual Account) -> langsung tandai manual
            if (! self::apakahMetodeMendukungRefundOtomatis($metode) || empty($locked->midtrans_order_id)) {
                $pesanError = empty($locked->midtrans_order_id)
                    ? 'Transaksi tidak memiliki midtrans_order_id sehingga perlu refund manual.'
                    : "Metode pembayaran {$metode} tidak mendukung refund otomatis Midtrans API.";

                self::tandaiRefundManual($locked, $pesanError, false);

                return [
                    'status' => 'manual',
                    'pesan'  => "Metode pembayaran {$metode} tidak mendukung refund otomatis. Pengembalian dana diproses manual oleh tim kami.",
                ];
            }

            $gateway = app(MidtransGateway::class);
            $logSebelumnya = PembayaranRefundLog::where('pesanan_id', $locked->id)->first();

            // Jika sebelumnya gagal/timeout, cek status Midtrans dulu agar refund tidak terkirim dua kali
            if ($logSebelumnya && (int) $logSebelumnya->jumlah_percobaan > 0) {
                if (self::sudahRefundDiMidtrans($gateway, (string) $locked->midtrans_order_id)) {
                    self::tandaiRefundBerhasil($locked);
                    return ['status' => 'berhasil', 'pesan' => 'Pengembalian dana penuh telah diproses.'];
                }
            }

            try {
                $gateway->refund((string) $locked->midtrans_order_id, [
                    'refund_key' => $locked->refund_key,
                    'amount'     => (int) $locked->total,
                    'reason'     => $alasan,
                ]);

                self::tandaiRefundBerhasil($locked);
                Log::info("Refund penuh berhasil untuk pesanan {$locked->kode} ({$alasan}).");

                return ['status' => 'berhasil', 'pesan' => 'Pengembalian dana penuh telah diproses.'];
            } catch (\Throwable $e) {
                $errorMsg = $e->getMessage();
                Log::error("Gagal memanggil Midtrans refund untuk pesanan {$locked->kode}: {$errorMsg}");

                // Antisipasi timeout: cek status transaksi di Midtrans sebelum menjadwalkan retry
                if (self::sudahRefundDiMidtrans($gateway, (string) $locked->midtrans_order_id)) {
                    self::tandaiRefundBerhasil($locked);
                    return ['status' => 'berhasil', 'pesan' => 'Pengembalian dana penuh telah diproses.'];
                }

                $statusAkhir = self::catatKegagalanDanJadwalkanRetry($locked, $errorMsg);

                return [
                    'status' => $statusAkhir,
                    'pesan'  => $statusAkhir === 'manual'
                        ? 'Pengembalian dana gagal otomatis setelah beberapa percobaan dan akan ditangani manual.'
                        : 'Pengembalian dana sedang dijadwalkan untuk diproses otomatis.',
                ];
            }
        } finally {
            optional($lock)->release();
        }
    }

    /**
     * Memproses ulang seluruh refund yang tertunda ('menunggu' belum tercatat log maupun 'pending_retry' yang jatuh tempo).
     */
    public static function cobaUlangSemuaRefund(): int
    {
        $sekarang = now('Asia/Jakarta');
        $diproses = 0;

        // 1. Log retry yang sudah masuk jadwal percobaan berikutnya
        $dueLogs = PembayaranRefundLog::with('pesanan')
            ->where('status', PembayaranRefundLog::STATUS_PENDING_RETRY)
            ->where('jumlah_percobaan', '<', self::MAKS_PERCOBAAN)
            ->whereNotNull('percobaan_berikutnya_at')
            ->where('percobaan_berikutnya_at', '<=', $sekarang)
            ->get();

        $sudahId = [];
        foreach ($dueLogs as $log) {
            if (! $log->pesanan) {
                continue;
            }
            $sudahId[] = $log->pesanan->id;
            self::prosesRefundPesanan(
                $log->pesanan,
                (string) ($log->pesanan->alasan_batal ?: 'Retry refund otomatis')
            );
            $diproses++;
        }

        // 2. Pesanan batal dengan refund_status='menunggu' (mis. crash setelah commit) atau sedang_diproses macet > 5 menit
        $tertinggal = Pesanan::whereIn('status', ['dibatalkan', 'ditolak'])
            ->where('status_bayar', 'lunas')
            ->where('total', '>', 0)
            ->where(function ($q) use ($sekarang) {
                $q->where('refund_status', 'menunggu')
                    ->orWhereNull('refund_status')
                    ->orWhere(function ($sub) use ($sekarang) {
                        $sub->where('refund_status', 'sedang_diproses')
                            ->where('refund_diproses_pada', '<=', $sekarang->copy()->subMinutes(5));
                    });
            })
            ->whereDoesntHave('refundLog', function ($q) {
                $q->whereIn('status', [
                    PembayaranRefundLog::STATUS_BERHASIL,
                    PembayaranRefundLog::STATUS_MANUAL,
                ]);
            })
            ->when($sudahId !== [], fn ($q) => $q->whereNotIn('id', $sudahId))
            ->get();

        foreach ($tertinggal as $pesanan) {
            $log = $pesanan->refundLog;
            if (
                $log
                && $log->status === PembayaranRefundLog::STATUS_PENDING_RETRY
                && $log->percobaan_berikutnya_at
                && $log->percobaan_berikutnya_at->greaterThan($sekarang)
            ) {
                continue;
            }

            self::prosesRefundPesanan(
                $pesanan,
                (string) ($pesanan->alasan_batal ?: 'Pembatalan otomatis sistem')
            );
            $diproses++;
        }

        return $diproses;
    }

    /**
     * Kompatibilitas pemanggil lama.
     */
    public static function refundPenuh(Pesanan $pesanan, string $alasan = 'Dibatalkan'): bool
    {
        $hasil = self::prosesRefundPesanan($pesanan, $alasan);

        return in_array($hasil['status'], ['berhasil', 'tidak_perlu'], true);
    }

    private static function sudahRefundDiMidtrans(MidtransGateway $gateway, string $orderId): bool
    {
        try {
            $ts = $gateway->status($orderId);
            $st = strtolower((string) ($ts->transaction_status ?? ''));
            return in_array($st, ['refund', 'partial_refund'], true);
        } catch (\Throwable) {
            return false;
        }
    }

    private static function tandaiRefundBerhasil(Pesanan $pesanan): void
    {
        $sekarang = now('Asia/Jakarta');

        DB::transaction(function () use ($pesanan, $sekarang) {
            $locked = Pesanan::where('id', $pesanan->id)->lockForUpdate()->first();
            if (! $locked) {
                return;
            }

            $locked->status_bayar         = 'refund';
            $locked->refund_status        = 'berhasil';
            $locked->refund_diproses_pada = $sekarang;
            $locked->save();

            $log = PembayaranRefundLog::where('pesanan_id', $locked->id)->first();
            if ($log) {
                $log->update([
                    'status'                  => PembayaranRefundLog::STATUS_BERHASIL,
                    'terakhir_dicoba_at'      => $sekarang,
                    'percobaan_berikutnya_at' => null,
                ]);
            }
        });
    }

    private static function tandaiRefundManual(Pesanan $pesanan, string $pesanError, bool $naikkanPercobaan = true): void
    {
        $sekarang = now('Asia/Jakarta');

        DB::transaction(function () use ($pesanan, $pesanError, $naikkanPercobaan, $sekarang) {
            $locked = Pesanan::where('id', $pesanan->id)->lockForUpdate()->first();
            if (! $locked) {
                return;
            }

            $locked->refund_status        = 'gagal_manual';
            $locked->refund_diproses_pada = $sekarang;
            $locked->save();

            $logLama = PembayaranRefundLog::where('pesanan_id', $locked->id)->first();
            $percobaan = $naikkanPercobaan
                ? min(self::MAKS_PERCOBAAN, (int) ($logLama?->jumlah_percobaan ?? 0) + 1)
                : (int) ($logLama?->jumlah_percobaan ?? 0);

            PembayaranRefundLog::updateOrCreate(
                ['pesanan_id' => $locked->id],
                [
                    'midtrans_order_id'       => $locked->midtrans_order_id,
                    'refund_key'              => $locked->refund_key,
                    'metode'                  => $locked->metode,
                    'nominal'                 => (int) $locked->total,
                    'status'                  => PembayaranRefundLog::STATUS_MANUAL,
                    'jumlah_percobaan'        => $percobaan,
                    'pesan_error'             => $pesanError,
                    'terakhir_dicoba_at'      => $sekarang,
                    'percobaan_berikutnya_at' => null,
                ]
            );
        });
    }

    private static function catatKegagalanDanJadwalkanRetry(Pesanan $pesanan, string $pesanError): string
    {
        $sekarang = now('Asia/Jakarta');

        return DB::transaction(function () use ($pesanan, $pesanError, $sekarang) {
            $locked = Pesanan::where('id', $pesanan->id)->lockForUpdate()->first();
            if (! $locked) {
                return 'manual';
            }

            $logLama = PembayaranRefundLog::where('pesanan_id', $locked->id)->lockForUpdate()->first();
            $percobaan = (int) ($logLama?->jumlah_percobaan ?? 0) + 1;

            if ($percobaan >= self::MAKS_PERCOBAAN) {
                $locked->refund_status        = 'gagal_manual';
                $locked->refund_diproses_pada = $sekarang;
                $locked->save();

                PembayaranRefundLog::updateOrCreate(
                    ['pesanan_id' => $locked->id],
                    [
                        'midtrans_order_id'       => $locked->midtrans_order_id,
                        'refund_key'              => $locked->refund_key,
                        'metode'                  => $locked->metode,
                        'nominal'                 => (int) $locked->total,
                        'status'                  => PembayaranRefundLog::STATUS_MANUAL,
                        'jumlah_percobaan'        => $percobaan,
                        'pesan_error'             => $pesanError,
                        'terakhir_dicoba_at'      => $sekarang,
                        'percobaan_berikutnya_at' => null,
                    ]
                );

                return 'manual';
            }

            // Exponential backoff: 2, 4, 8, 16 menit
            $menitTunda = (int) pow(2, $percobaan);
            $berikutnya = $sekarang->copy()->addMinutes($menitTunda);

            $locked->refund_status        = 'menunggu';
            $locked->refund_diproses_pada = $sekarang;
            $locked->save();

            PembayaranRefundLog::updateOrCreate(
                ['pesanan_id' => $locked->id],
                [
                    'midtrans_order_id'       => $locked->midtrans_order_id,
                    'refund_key'              => $locked->refund_key,
                    'metode'                  => $locked->metode,
                    'nominal'                 => (int) $locked->total,
                    'status'                  => PembayaranRefundLog::STATUS_PENDING_RETRY,
                    'jumlah_percobaan'        => $percobaan,
                    'pesan_error'             => $pesanError,
                    'terakhir_dicoba_at'      => $sekarang,
                    'percobaan_berikutnya_at' => $berikutnya,
                ]
            );

            return 'pending_retry';
        });
    }
}
