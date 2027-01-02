<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Pesanan extends Model
{
    protected $table = 'pesanans';

    const STATUS_PENDING_PAYMENT     = 'PENDING_PAYMENT';
    const STATUS_WAITING_PREPARATION = 'WAITING_PREPARATION';
    const STATUS_IN_PREPARATION      = 'IN_PREPARATION';
    const STATUS_READY_FOR_PICKUP    = 'READY_FOR_PICKUP';
    const STATUS_COMPLETED           = 'COMPLETED';
    const STATUS_CANCELLED           = 'CANCELLED';

    protected $fillable = [
        'kode', 'user_id', 'produk_id', 'id_mitra',
        'penjual', 'inisial', 'alamat', 'produk', 'skema_harga', 'gambar',
        'metode', 'qty', 'harga_satuan', 'harga_asli_satuan', 'biaya_layanan', 'total',
        'co2', 'makanan', 'status', 'rating', 'catatan',
        'midtrans_order_id', 'status_bayar', 'bayar_kedaluwarsa_at', 'snap_redirect_url', 'nilai_sedekah',
        'kode_ambil', 'estimasi_menit', 'batas_respons', 'diterima_pada', 'siap_at', 'batas_ambil', 'diambil_at',
        'dibatalkan_pada', 'alasan_batal', 'sumber_batal', 'stok_dikembalikan_pada',
        'refund_key', 'refund_status', 'refund_diproses_pada',
    ];

    protected static function booted(): void
    {
        static::saving(function (Pesanan $p) {
            $p->attributes['total'] = (int) (($p->qty * $p->harga_satuan) + $p->biaya_layanan);
        });
    }

    protected $casts = [
        'co2'                  => 'float',
        'makanan'              => 'float',
        'qty'                  => 'integer',
        'rating'               => 'integer',
        'batas_respons'        => 'datetime',
        'diterima_pada'        => 'datetime',
        'siap_at'              => 'datetime',
        'batas_ambil'          => 'datetime',
        'diambil_at'           => 'datetime',
        'dibatalkan_pada'        => 'datetime',
        'bayar_kedaluwarsa_at'   => 'datetime',
        'stok_dikembalikan_pada' => 'datetime',
        'refund_diproses_pada'   => 'datetime',
    ];

    public function user()          { return $this->belongsTo(User::class); }
    public function mitra()         { return $this->belongsTo(Mitra::class, 'id_mitra', 'id_mitra'); }
    public function produk()        { return $this->belongsTo(Produk::class, 'produk_id'); }
    public function ulasan()        { return $this->hasOne(Ulasan::class, 'id_pesanan'); }
    public function lokasiPembeli() { return $this->hasOne(LokasiPembeli::class, 'pesanan_id'); }
    public function refundLog()     { return $this->hasOne(PembayaranRefundLog::class, 'pesanan_id'); }

    /**
     * Evaluasi apakah pembeli boleh membatalkan pesanan pada status saat ini.
     *
     * @return array{boleh: bool, kode: ?string, pesan: ?string}
     */
    public function evaluasiPembatalanPembeli(): array
    {
        $status = strtolower(trim((string) $this->status));
        $statusBayar = strtolower(trim((string) $this->status_bayar));
        $sumberBatal = strtolower(trim((string) $this->sumber_batal));
        $alasanBatal = strtolower(trim((string) $this->alasan_batal));

        if ($status === 'diproses' || $this->status === self::STATUS_IN_PREPARATION) {
            return [
                'boleh' => false,
                'kode'  => 'ORDER_IN_PROCESS',
                'pesan' => 'Pesanan tidak bisa dibatalkan karena sedang disiapkan mitra.',
            ];
        }

        if ($status === 'siap' || $this->status === self::STATUS_READY_FOR_PICKUP) {
            return [
                'boleh' => false,
                'kode'  => 'ORDER_READY',
                'pesan' => 'Pesanan tidak bisa dibatalkan karena sudah siap diambil.',
            ];
        }

        if ($status === 'selesai' || $this->status === self::STATUS_COMPLETED) {
            return [
                'boleh' => false,
                'kode'  => 'ORDER_COMPLETED',
                'pesan' => 'Pesanan tidak bisa dibatalkan karena sudah diambil.',
            ];
        }

        if ($status === 'tidak_diambil' || $status === 'expired_not_picked_up') {
            return [
                'boleh' => false,
                'kode'  => 'ORDER_EXPIRED',
                'pesan' => 'Pesanan sudah hangus karena melewati batas pengambilan. Dana tidak dikembalikan.',
            ];
        }

        if (
            $status === 'ditolak'
            || (in_array($status, ['dibatalkan', strtolower(self::STATUS_CANCELLED)], true)
                && ($sumberBatal === 'mitra' || str_contains($alasanBatal, 'ditolak')))
        ) {
            return [
                'boleh' => false,
                'kode'  => 'ORDER_REJECTED',
                'pesan' => 'Pesanan sudah ditolak mitra. Pengembalian dana diproses otomatis.',
            ];
        }

        if ($status === 'dibatalkan' || $this->status === self::STATUS_CANCELLED) {
            return [
                'boleh' => false,
                'kode'  => 'ORDER_ALREADY_CANCELLED',
                'pesan' => 'Pesanan ini sudah dibatalkan sebelumnya.',
            ];
        }

        if ($status === 'menunggu' || $this->status === self::STATUS_WAITING_PREPARATION || $this->status === self::STATUS_PENDING_PAYMENT) {
            if ($statusBayar !== 'lunas' && (int) $this->total > 0) {
                return [
                    'boleh' => false,
                    'kode'  => 'ORDER_PENDING_PAYMENT',
                    'pesan' => 'Pesanan belum dibayar. Selesaikan pembayaran atau tunggu hingga kedaluwarsa otomatis.',
                ];
            }

            return ['boleh' => true, 'kode' => null, 'pesan' => null];
        }

        return [
            'boleh' => false,
            'kode'  => 'ORDER_INVALID_STATUS',
            'pesan' => 'Pesanan tidak dapat dibatalkan pada status saat ini.',
        ];
    }

    public function hitungBatasSiap(): ?\Carbon\Carbon
    {
        if (! $this->diterima_pada) {
            return null;
        }
        $menit = (int) ($this->estimasi_menit ?: 20) + (int) config('pesanan.toleransi_siap_menit', 10);
        return $this->diterima_pada->copy()->addMinutes($menit);
    }

    public function apakahStatusFinal(): bool
    {
        return in_array($this->status, [
            'selesai',
            'dibatalkan',
            'ditolak',
            'tidak_diambil',
            self::STATUS_COMPLETED,
            self::STATUS_CANCELLED,
        ], true);
    }

    public function getTotalAttribute(): int
    {
        return ($this->qty * $this->harga_satuan) + $this->biaya_layanan;
    }

    public function toApi(): array
    {
        $t = $this->created_at ? $this->created_at->copy()->timezone('Asia/Jakarta') : now()->timezone('Asia/Jakarta');

        $statusEnum = match ($this->status) {
            'diproses', self::STATUS_IN_PREPARATION        => self::STATUS_IN_PREPARATION,
            'siap', self::STATUS_READY_FOR_PICKUP          => self::STATUS_READY_FOR_PICKUP,
            'selesai', self::STATUS_COMPLETED              => self::STATUS_COMPLETED,
            'tidak_diambil'                                => 'EXPIRED_NOT_PICKED_UP',
            'dibatalkan', 'ditolak', self::STATUS_CANCELLED => self::STATUS_CANCELLED,
            default                                        => ($this->status_bayar === 'lunas' || (int) $this->total <= 0)
                ? self::STATUS_WAITING_PREPARATION
                : self::STATUS_PENDING_PAYMENT,
        };

        $statusLabel = match ($statusEnum) {
            self::STATUS_PENDING_PAYMENT     => 'Menunggu Pembayaran',
            self::STATUS_WAITING_PREPARATION => 'Menunggu Konfirmasi Toko',
            self::STATUS_IN_PREPARATION      => 'Sedang Disiapkan',
            self::STATUS_READY_FOR_PICKUP    => 'Siap Diambil',
            self::STATUS_COMPLETED           => 'Selesai',
            'EXPIRED_NOT_PICKED_UP'          => 'Hangus',
            self::STATUS_CANCELLED           => ($this->status_bayar === 'kedaluwarsa' || $this->sumber_batal === 'sistem')
                ? 'Kedaluwarsa'
                : (($this->status === 'ditolak' || $this->sumber_batal === 'mitra') ? 'Ditolak Mitra' : 'Dibatalkan'),
        };

        $evaluasiBatal = $this->evaluasiPembatalanPembeli();

        $estMin = (int) ($this->estimasi_menit ?: 20);
        $estimasiWaktu = $t->copy()->addMinutes($estMin)->format('H.i') . ' WIB';

        $isSiap = in_array($this->status, ['siap', self::STATUS_READY_FOR_PICKUP]);
        $isSelesai = in_array($this->status, ['selesai', self::STATUS_COMPLETED]);

        $path = $this->gambar ? ltrim($this->gambar, '/') : null;
        if ($path && !str_starts_with($path, 'http://') && !str_starts_with($path, 'https://')) {
            if (str_starts_with($path, 'storage/')) {
                $path = substr($path, 8);
            }
            try {
                $root = request()->root();
                $gambarUrl = !empty($root) ? (rtrim($root, '/') . '/api/foto/' . $path) : url('api/foto/' . $path);
            } catch (\Throwable $e) {
                $gambarUrl = url('api/foto/' . $path);
            }
        } else {
            $gambarUrl = $path;
        }

        $namaProduk = $this->getRawOriginal('produk')
            ?: $this->getRelationValue('produk')?->nama
            ?: '';

        $waktuBayar = ($this->status_bayar === 'lunas' && $this->updated_at)
            ? $this->updated_at->copy()->timezone('Asia/Jakarta')
            : $t;
        $subtotal = (int) ($this->qty * $this->harga_satuan);
        $potonganVoucher = (int) ($this->potongan_voucher ?? 0);

        return [
            'id'                => $this->id,
            'kode'              => $this->kode,
            'tanggal'           => $t->isToday() ? 'Hari ini' : $t->locale('id')->translatedFormat('d M Y'),
            'jam'               => $t->format('H.i'),
            'waktu_transaksi'   => $waktuBayar->locale('id')->translatedFormat('d M Y, H.i'),
            'penjual'           => $this->penjual ?: $this->mitra?->nama_usaha,
            'inisial'           => $this->inisial,
            'foto_toko'         => $this->mitra?->fotoProfilUrl(),
            'alamat'            => $this->alamat,
            'produk'            => $namaProduk,
            'items'             => [[
                'nama'         => $namaProduk,
                'qty'          => (int) $this->qty,
                'harga_satuan' => (int) $this->harga_satuan,
                'subtotal'     => $subtotal,
            ]],
            'skema_harga'       => $this->skema_harga ?? 'diskon',
            'is_sedekah'        => ($this->skema_harga === 'sedekah') || ((int) $this->harga_satuan === 0),
            'nilai_sedekah'     => (int) ($this->nilai_sedekah ?? 0),
            'gambar'            => $gambarUrl,
            'image_url'         => $gambarUrl,
            'metode'            => $this->metode ?: 'QRIS',
            'qty'               => $this->qty,
            'harga_satuan'      => (int) $this->harga_satuan,
            'harga_asli_satuan' => (int) $this->harga_asli_satuan,
            'subtotal'          => $subtotal,
            'biaya_layanan'     => (int) $this->biaya_layanan,
            'potongan_voucher'  => $potonganVoucher,
            'total'             => $this->total,
            'co2'               => $this->co2,
            'makanan'           => $this->makanan,
            'status'            => $this->status,        // 'menunggu' | 'siap' | 'selesai' | 'dibatalkan'
            'status_enum'       => $statusEnum,          // PENDING_PAYMENT | WAITING_PREPARATION | READY_FOR_PICKUP | COMPLETED | CANCELLED
            'status_label'      => $statusLabel,
            'status_bayar'        => $this->status_bayar,  // 'belum' | 'menunggu' | 'lunas' | 'kedaluwarsa' | 'gagal' | 'refund'
            'bayar_kedaluwarsa_at' => $this->bayar_kedaluwarsa_at?->toIso8601String(),
            'snap_redirect_url'   => $this->snap_redirect_url,
            'rating'            => $this->ulasan?->rating ?? $this->rating,
            'catatan'           => $this->catatan,
            'estimasi_menit'    => $estMin,
            'estimasi_waktu'    => $estimasiWaktu,
            // Kode ambil hanya dibuka ke pembeli setelah status 'siap'
            'kode_ambil'           => $isSiap ? $this->kode_ambil : null,
            'batas_respons'        => $this->batas_respons?->copy()->timezone('Asia/Jakarta')->toIso8601String(),
            'diterima_pada'        => $this->diterima_pada?->copy()->timezone('Asia/Jakarta')->toIso8601String(),
            'batas_siap'           => $this->hitungBatasSiap()?->copy()->timezone('Asia/Jakarta')->toIso8601String(),
            'batas_ambil'          => $this->batas_ambil?->copy()->timezone('Asia/Jakarta')->toIso8601String(),
            'dibatalkan_pada'        => $this->dibatalkan_pada?->copy()->timezone('Asia/Jakarta')->toIso8601String(),
            'alasan_batal'           => $this->alasan_batal,
            'sumber_batal'           => $this->sumber_batal,
            'refund_status'          => $this->refund_status,
            'boleh_batal'            => $evaluasiBatal['boleh'],
            'kode_tolak_batal'       => $evaluasiBatal['kode'],
            'alasan_tidak_bisa_batal' => $evaluasiBatal['pesan'],
            'waktu_server'         => now('Asia/Jakarta')->toIso8601String(),
            'berbagi_lokasi'       => (bool) ($this->lokasiPembeli?->berbagi_lokasi ?? false),
            'waktu_selesai_produk' => ($ws = $this->getRelationValue('produk')?->waktu_selesai)
                ? substr((string) $ws, 0, 5)
                : null,
            'telp_toko'         => $this->mitra?->no_whatsapp,
            'lat'               => $this->mitra?->latitude,
            'lng'               => $this->mitra?->longitude,
            'baru'              => $isSelesai && $this->ulasan === null && $this->rating === null,
            'pembeli_nama'      => $this->user?->name ?: 'Pelanggan LastBite',
            'pembeli_hp'        => $this->user?->no_hp,
            'created_at'        => $this->created_at?->toIso8601String(),
        ];
    }
}
