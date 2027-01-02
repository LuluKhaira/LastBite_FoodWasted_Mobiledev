<?php

namespace App\Services;

use App\Http\Controllers\Api\PembayaranController;
use App\Models\LokasiPembeli;
use App\Models\Notifikasi;
use App\Models\Pesanan;
use App\Models\Produk;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Schema;

class PembatalanPesananService
{
    public const SUMBER_PEMBELI = 'pembeli';
    public const SUMBER_MITRA   = 'mitra';
    public const SUMBER_SISTEM  = 'sistem';

    /**
     * Memproses pesanan yang melewati batas waktu konfirmasi (menunggu),
     * batas waktu penyiapan (diproses), maupun batas pembayaran (belum/menunggu)
     * secara langsung saat API diakses (tanpa harus menunggu cron).
     */
    public static function sinkronkanKedaluwarsaSekarang(?int $mitraId = null, ?int $userId = null): int
    {
        if (! Schema::hasTable('pesanans') || ! Schema::hasColumn('pesanans', 'sumber_batal')) {
            return 0;
        }

        $sekarang = now('Asia/Jakarta');
        $jumlah   = 0;

        // 1. Pembayaran Midtrans belum selesai melewati bayar_kedaluwarsa_at
        $qBayar = Pesanan::where('status', 'menunggu')
            ->whereIn('status_bayar', ['belum', 'menunggu'])
            ->whereNotNull('bayar_kedaluwarsa_at')
            ->where('bayar_kedaluwarsa_at', '<=', $sekarang);
        if ($mitraId !== null) {
            $qBayar->where('id_mitra', $mitraId);
        }
        if ($userId !== null) {
            $qBayar->where('user_id', $userId);
        }
        foreach ($qBayar->limit(30)->get() as $p) {
            if ((int) $p->total <= 0) {
                continue;
            }
            PembayaranController::batalkanDanKembalikanStok($p, 'kedaluwarsa');
            $jumlah++;
        }

        // 2. Menunggu konfirmasi toko (lunas/gratis) melewati batas_respons -> batal otomatis + refund
        $qRespons = Pesanan::where('status', 'menunggu')
            ->whereNotNull('batas_respons')
            ->where('batas_respons', '<=', $sekarang);
        if ($mitraId !== null) {
            $qRespons->where('id_mitra', $mitraId);
        }
        if ($userId !== null) {
            $qRespons->where('user_id', $userId);
        }
        foreach ($qRespons->limit(30)->get() as $p) {
            if ($p->status_bayar !== 'lunas' && (int) $p->total > 0) {
                continue;
            }
            $res = self::batalkanOtomatis(
                $p,
                'Waktu konfirmasi toko habis (kedaluwarsa).',
                "Maaf, pesanan #{$p->kode} dibatalkan otomatis karena toko melewati batas waktu konfirmasi. Dana dikembalikan penuh."
            );
            if ($res['ok']) {
                $jumlah++;
            }
        }

        // 3. Sedang diproses melewati batas siap -> batal otomatis + refund
        $qDiproses = Pesanan::where('status', 'diproses')
            ->whereNotNull('diterima_pada');
        if ($mitraId !== null) {
            $qDiproses->where('id_mitra', $mitraId);
        }
        if ($userId !== null) {
            $qDiproses->where('user_id', $userId);
        }
        foreach ($qDiproses->limit(30)->get() as $p) {
            $batasSiap = $p->hitungBatasSiap();
            if (! $batasSiap || $sekarang->lessThan($batasSiap)) {
                continue;
            }
            $res = self::batalkanOtomatis(
                $p,
                'Waktu penyiapan toko habis (kedaluwarsa).',
                "Maaf, pesanan #{$p->kode} dibatalkan otomatis karena toko melewati batas waktu penyiapan. Dana dikembalikan penuh."
            );
            if ($res['ok']) {
                $jumlah++;
            }
        }

        return $jumlah;
    }

    /**
     * Pembatalan oleh pembeli (hanya milik sendiri & status Menunggu Konfirmasi).
     *
     * @return array{ok: bool, http_status: int, code: ?string, message: string, data: ?array, refund: ?array}
     */
    public static function batalkanOlehPembeli(int $userId, string $kodeAtauId): array
    {
        $pesanan = Pesanan::where('user_id', $userId)
            ->where(function ($q) use ($kodeAtauId) {
                $q->where('kode', $kodeAtauId)->orWhere('id', $kodeAtauId);
            })
            ->first();

        if (! $pesanan) {
            return [
                'ok'          => false,
                'http_status' => 404,
                'code'        => 'ORDER_NOT_FOUND',
                'message'     => 'Pesanan tidak ditemukan.',
                'data'        => null,
                'refund'      => null,
            ];
        }

        return self::batalkan(
            $pesanan,
            self::SUMBER_PEMBELI,
            'Dibatalkan oleh pembeli'
        );
    }

    /**
     * Penolakan oleh mitra (status = 'ditolak', hanya dari Menunggu Konfirmasi).
     */
    public static function tolakOlehMitra(Pesanan $pesanan, string $alasan = 'Ditolak oleh mitra'): array
    {
        return self::batalkan(
            $pesanan,
            self::SUMBER_MITRA,
            $alasan
        );
    }

    /**
     * Pembatalan otomatis sistem akibat batas waktu respons/penyiapan habis (bukan Hangus).
     */
    public static function batalkanOtomatis(
        Pesanan $pesanan,
        string $alasan,
        ?string $pesanNotifPelanggan = null
    ): array {
        return self::batalkan(
            $pesanan,
            self::SUMBER_SISTEM,
            $alasan,
            $pesanNotifPelanggan
        );
    }

    /**
     * Fungsi terpusat untuk 3 pemicu pembatalan:
     * 1) transaksi DB atomik + lockForUpdate (ubah status + kembalikan stok idempoten),
     * 2) notifikasi + proses refund di luar transaksi DB.
     *
     * @return array{ok: bool, http_status: int, code: ?string, message: string, data: ?array, refund: ?array}
     */
    public static function batalkan(
        Pesanan $pesanan,
        string $sumber,
        string $alasan,
        ?string $pesanNotifPelanggan = null
    ): array {
        $hasilTx = DB::transaction(function () use ($pesanan, $sumber, $alasan) {
            $locked = Pesanan::where('id', $pesanan->id)->lockForUpdate()->first();
            if (! $locked) {
                return [
                    'ok'          => false,
                    'http_status' => 404,
                    'code'        => 'ORDER_NOT_FOUND',
                    'message'     => 'Pesanan tidak ditemukan.',
                ];
            }

            if ($sumber === self::SUMBER_PEMBELI) {
                $eval = $locked->evaluasiPembatalanPembeli();
                if (! $eval['boleh']) {
                    return [
                        'ok'          => false,
                        'http_status' => 409,
                        'code'        => $eval['kode'],
                        'message'     => $eval['pesan'],
                    ];
                }
                $statusBaru = 'dibatalkan';
            } elseif ($sumber === self::SUMBER_MITRA) {
                if ($locked->apakahStatusFinal()) {
                    return [
                        'ok'          => false,
                        'http_status' => 422,
                        'code'        => 'ORDER_ALREADY_FINAL',
                        'message'     => 'Pesanan sudah kedaluwarsa dan tidak bisa diproses.',
                    ];
                }
                if ($locked->status !== 'menunggu') {
                    return [
                        'ok'          => false,
                        'http_status' => 422,
                        'code'        => 'ORDER_INVALID_STATUS',
                        'message'     => 'Pesanan yang sudah diterima atau siap tidak dapat ditolak.',
                    ];
                }
                if ($locked->batas_respons && now('Asia/Jakarta')->greaterThan($locked->batas_respons)) {
                    return [
                        'ok'          => false,
                        'http_status' => 422,
                        'code'        => 'ORDER_RESPONSE_EXPIRED',
                        'message'     => 'Pesanan sudah kedaluwarsa dan tidak bisa diproses.',
                    ];
                }
                $statusBaru = 'ditolak';
            } else {
                // SUMBER_SISTEM: pembatalan otomatis hanya untuk menunggu/diproses (bukan siap/hangus/final)
                if (! in_array($locked->status, ['menunggu', 'diproses'], true)) {
                    return [
                        'ok'          => false,
                        'http_status' => 409,
                        'code'        => 'ORDER_INVALID_STATUS',
                        'message'     => 'Pesanan tidak dalam status yang dapat dibatalkan otomatis.',
                    ];
                }
                $statusBaru = 'dibatalkan';
            }

            // Revisi 3 & 4: stok selalu dikembalikan untuk 3 pemicu pembatalan, secara idempoten.
            self::kembalikanStokIdempoten($locked);

            $perluRefund = $locked->status_bayar === 'lunas'
                && (int) $locked->total > 0
                && $locked->skema_harga !== 'sedekah';

            $locked->status          = $statusBaru;
            $locked->sumber_batal    = $sumber;
            $locked->alasan_batal    = $alasan;
            $locked->dibatalkan_pada = $locked->dibatalkan_pada ?: now('Asia/Jakarta');

            if ($perluRefund) {
                $locked->refund_status = $locked->refund_status === 'berhasil' ? 'berhasil' : 'menunggu';
                $locked->refund_key    = $locked->refund_key ?: ('refund-' . ($locked->kode ?: $locked->id));
            } elseif (empty($locked->refund_status)) {
                $locked->refund_status = 'tidak_perlu';
            }

            $locked->save();

            LokasiPembeli::where('pesanan_id', $locked->id)->delete();

            return [
                'ok'          => true,
                'pesanan'     => $locked,
                'perluRefund' => $perluRefund,
            ];
        });

        if (! ($hasilTx['ok'] ?? false)) {
            return [
                'ok'          => false,
                'http_status' => $hasilTx['http_status'],
                'code'        => $hasilTx['code'],
                'message'     => $hasilTx['message'],
                'data'        => null,
                'refund'      => null,
            ];
        }

        /** @var Pesanan $pesananTersimpan */
        $pesananTersimpan = $hasilTx['pesanan'];

        // Refund diproses DI LUAR transaksi database
        $refundHasil = ['status' => 'tidak_perlu', 'pesan' => ''];
        if ($hasilTx['perluRefund']) {
            $refundHasil = PembayaranRefundService::prosesRefundPesanan($pesananTersimpan, $alasan);
        }

        self::kirimNotifikasiPembatalan($pesananTersimpan, $sumber, $alasan, $refundHasil, $pesanNotifPelanggan);

        $segar = $pesananTersimpan->fresh(['mitra', 'produk', 'user', 'ulasan', 'lokasiPembeli']) ?: $pesananTersimpan;

        $pesanSukses = match ($sumber) {
            self::SUMBER_PEMBELI => match ($refundHasil['status']) {
                'berhasil'      => 'Pesanan berhasil dibatalkan. Pengembalian dana penuh telah diproses.',
                'manual'        => "Pesanan berhasil dibatalkan. Karena metode {$segar->metode} tidak mendukung refund otomatis, pengembalian dana diproses manual oleh tim LastBite.",
                'pending_retry', 'terkunci' => 'Pesanan berhasil dibatalkan. Pengembalian dana sedang diproses otomatis.',
                default         => 'Pesanan berhasil dibatalkan.',
            },
            self::SUMBER_MITRA => 'Pesanan ditolak oleh mitra.',
            default            => 'Pesanan dibatalkan otomatis oleh sistem.',
        };

        Log::info("Pesanan {$segar->kode} dibatalkan (sumber: {$sumber}, alasan: {$alasan}, refund: {$refundHasil['status']}).");

        return [
            'ok'          => true,
            'http_status' => 200,
            'code'        => null,
            'message'     => $pesanSukses,
            'data'        => $segar->toApi(),
            'refund'      => $refundHasil,
        ];
    }

    /**
     * Mengembalikan stok produk tepat satu kali per pesanan menggunakan guard `stok_dikembalikan_pada`.
     * Dipakai oleh PembatalanPesananService, CekPembayaranKedaluwarsa, dan webhook Midtrans.
     */
    public static function kembalikanStokIdempoten(Pesanan $lockedPesanan): bool
    {
        if ($lockedPesanan->stok_dikembalikan_pada !== null) {
            return false;
        }

        if ($lockedPesanan->produk_id && (int) $lockedPesanan->qty > 0) {
            $produk = Produk::where('id', $lockedPesanan->produk_id)->lockForUpdate()->first();
            if ($produk) {
                $produk->increment('stok', (int) $lockedPesanan->qty);
            }
        }

        $lockedPesanan->stok_dikembalikan_pada = now('Asia/Jakarta');

        return true;
    }

    private static function kirimNotifikasiPembatalan(
        Pesanan $pesanan,
        string $sumber,
        string $alasan,
        array $refundHasil,
        ?string $pesanNotifPelanggan
    ): void {
        try {
            if ($sumber === self::SUMBER_PEMBELI && $pesanan->id_mitra) {
                Notifikasi::kirimKeMitra(
                    (int) $pesanan->id_mitra,
                    'pesanan_batal',
                    'Pesanan Dibatalkan Pelanggan',
                    "Pesanan #{$pesanan->kode} telah dibatalkan oleh pelanggan.",
                    'pesanan_dibatalkan',
                    'pesanan',
                    $pesanan->id
                );
                return;
            }

            if ($sumber === self::SUMBER_MITRA && $pesanan->user_id) {
                $teksDana = match ($refundHasil['status']) {
                    'manual' => " Dana dikembalikan manual oleh tim kami (metode {$pesanan->metode}).",
                    'berhasil', 'pending_retry', 'terkunci' => ' Dana dikembalikan penuh.',
                    default => '',
                };
                $teksAlasan = ($alasan !== '' && $alasan !== 'Ditolak oleh mitra')
                    ? " Alasan: {$alasan}."
                    : '';

                Notifikasi::create([
                    'penerima_tipe'  => 'pelanggan',
                    'penerima_id'    => $pesanan->user_id,
                    'judul'          => 'Pesanan Ditolak Toko',
                    'pesan'          => "Maaf, pesanan #{$pesanan->kode} ditolak oleh toko.{$teksAlasan}{$teksDana}",
                    'jenis'          => 'pesanan_ditolak',
                    'is_peringatan'  => false,
                    'referensi_tipe' => 'pesanan',
                    'referensi_id'   => $pesanan->id,
                ]);
                return;
            }

            if ($sumber === self::SUMBER_SISTEM) {
                if ($pesanan->user_id) {
                    Notifikasi::create([
                        'penerima_tipe'  => 'pelanggan',
                        'penerima_id'    => $pesanan->user_id,
                        'judul'          => 'Pesanan Dibatalkan Otomatis',
                        'pesan'          => $pesanNotifPelanggan
                            ?: "Pesanan #{$pesanan->kode} dibatalkan otomatis ({$alasan}).",
                        'jenis'          => 'pesanan_batal',
                        'is_peringatan'  => false,
                        'referensi_tipe' => 'pesanan',
                        'referensi_id'   => $pesanan->id,
                    ]);
                }

                if ($pesanan->id_mitra) {
                    Notifikasi::kirimKeMitra(
                        (int) $pesanan->id_mitra,
                        'pesanan_batal',
                        'Pesanan Dibatalkan Sistem',
                        "Pesanan #{$pesanan->kode} dibatalkan otomatis ({$alasan}).",
                        'pesanan_dibatalkan',
                        'pesanan',
                        $pesanan->id
                    );
                }
            }
        } catch (\Throwable $e) {
            Log::warning("Gagal mengirim notifikasi pembatalan {$pesanan->kode}: " . $e->getMessage());
        }
    }
}
