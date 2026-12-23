<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;

class Produk extends Model
{
    /** Kategori tujuan default saat produk konsumsi manusia sudah lewat kadaluarsa. */
    public const KATEGORI_EXPIRED = 'Olahan Dapur';

    public const TIPE_DIMAKAN       = 'dimakan';
    public const TIPE_OLAHAN_DAPUR  = 'olahan_dapur';
    public const TIPE_PAKAN         = 'pakan';
    public const TIPE_KOMPOS        = 'kompos';

    public const SKEMA_DISKON  = 'diskon';
    public const SKEMA_SEDEKAH = 'sedekah';

    public const STATUS_PENGALIHAN_TIDAK    = 'tidak_dialihkan';
    public const STATUS_PENGALIHAN_AKAN     = 'akan_dialihkan';
    public const STATUS_PENGALIHAN_MENUNGGU  = 'menunggu';
    public const STATUS_PENGALIHAN_SELESAI   = 'selesai';
    public const STATUS_PENGALIHAN_DIALIHKAN = 'dialihkan';
    public const STATUS_PENGALIHAN_DIBUANG   = 'dibuang';

    protected $fillable = [
        'id_mitra', 'kategori_id', 'nama', 'deskripsi', 'tipe', 'kategori',
        'kategori_asli_id', 'skema_harga', 'kategori_asli', 'target_kategori_pengalihan',
        'target_kategori_id', 'bersedia_dialihkan', 'perkiraan_berat_per_paket',
        'status_pengalihan', 'berat_aktual', 'produk_surplus_id', 'dikonfirmasi_pada',
        'catatan_pengalihan', 'dialihkan_pada', 'gambar', 'tag', 'harga', 'harga_asli',
        'satuan', 'stok', 'stok_paket', 'porsi_per_paket', 'detail_isi_paket',
        'kuota', 'berat_kg', 'waktu_mulai', 'waktu_selesai',
        'kadaluarsa', 'rating', 'aktif', 'draf',
    ];

    protected $casts = [
        'kategori_id'               => 'integer',
        'kategori_asli_id'          => 'integer',
        'target_kategori_id'        => 'integer',
        'aktif'                     => 'boolean',
        'draf'                      => 'boolean',
        'rating'                    => 'float',
        'berat_kg'                  => 'float',
        'harga'                     => 'float',
        'harga_asli'                => 'float',
        'stok'                      => 'integer',
        'stok_paket'                => 'integer',
        'porsi_per_paket'           => 'integer',
        'kuota'                     => 'integer',
        'kadaluarsa'                => 'datetime',
        'dialihkan_pada'            => 'datetime',
        'bersedia_dialihkan'        => 'boolean',
        'perkiraan_berat_per_paket' => 'float',
        'berat_aktual'              => 'float',
        'dikonfirmasi_pada'         => 'datetime',
    ];

    public function kategori()
    {
        return $this->belongsTo(Kategori::class, 'kategori_id');
    }

    public function kategoriAsli()
    {
        return $this->belongsTo(Kategori::class, 'kategori_asli_id');
    }

    public function targetKategori()
    {
        return $this->belongsTo(Kategori::class, 'target_kategori_id');
    }

    public function getKategoriAttribute()
    {
        return $this->getRelationValue('kategori')?->nama ?? ($this->attributes['kategori'] ?? null);
    }

    public function getKategoriAsliAttribute()
    {
        return $this->getRelationValue('kategoriAsli')?->nama ?? ($this->attributes['kategori_asli'] ?? null);
    }

    public function getTargetKategoriPengalihanAttribute()
    {
        return $this->getRelationValue('targetKategori')?->nama ?? ($this->attributes['target_kategori_pengalihan'] ?? null);
    }

    public function getTipeAttribute()
    {
        return $this->getRelationValue('kategori')?->tipe ?? ($this->attributes['tipe'] ?? null);
    }

    public function mitra()
    {
        return $this->belongsTo(Mitra::class, 'id_mitra', 'id_mitra');
    }

    public function produkSurplus()
    {
        return $this->belongsTo(self::class, 'produk_surplus_id');
    }

    public function produkAsal()
    {
        return $this->hasOne(self::class, 'produk_surplus_id');
    }

    /** Produk yang menunggu konfirmasi pengalihan dari mitra. */
    public function scopeMenungguKonfirmasi($query)
    {
        return $query->where('status_pengalihan', self::STATUS_PENGALIHAN_MENUNGGU);
    }

    /** Menghitung estimasi sisa berat berdasarkan stok tersisa * perkiraan berat per paket */
    public function totalPerkiraanBeratSisa(): float
    {
        $stok = (int) ($this->stok ?? 0);
        $perkiraan = (float) ($this->perkiraan_berat_per_paket ?? 0);
        return round($stok * $perkiraan, 2);
    }

    /**
     * Konfirmasi pengalihan produk surplus ke pakan/kompos.
     * Menyimpan harga_per_kg yang ditentukan ke kolom harga dan harga_asli.
     */
    public function konfirmasiPengalihan(Kategori $kategori, float $beratAktual, ?int $hargaPerKg = null, ?string $catatan = null): self
    {
        $maxHarga = (int) ($kategori->harga_per_kg ?? 0);
        $hargaFinal = ($hargaPerKg !== null) ? min($maxHarga, max(0, $hargaPerKg)) : $maxHarga;

        $kategoriAsliNama = $this->kategoriAsli?->nama ?? $this->kategori?->nama ?? $this->kategori_asli ?? 'Konsumsi Manusia';
        $kategoriAsliId = $this->kategori_asli_id ?? $this->kategori_id;

        $surplus = self::create([
            'id_mitra'                   => $this->id_mitra,
            'nama'                       => 'Surplus ' . $kategori->nama . ' - ' . $this->nama,
            'deskripsi'                  => 'Bahan surplus dialihkan dari ' . $this->nama . ' (' . $beratAktual . ' kg). ' . ($catatan ?? 'Kondisi telah diperiksa mitra.'),
            'tipe'                       => $kategori->tipe,
            'kategori'                   => $kategori->nama,
            'kategori_id'                => $kategori->id,
            'kategori_asli'              => $kategoriAsliNama,
            'kategori_asli_id'           => $kategoriAsliId,
            'gambar'                     => $this->gambar,
            'harga'                      => (int) $hargaFinal,
            'harga_asli'                 => (int) $hargaFinal,
            'satuan'                     => '/paket',
            'stok'                       => max(1, (int) floor($beratAktual)),
            'stok_paket'                 => max(1, (int) floor($beratAktual)),
            'kuota'                      => max(1, (int) floor($beratAktual)),
            'berat_kg'                   => $beratAktual,
            'waktu_mulai'                => '00:00:00',
            'waktu_selesai'              => '23:59:00',
            'aktif'                      => true,
            'bersedia_dialihkan'         => false,
            'status_pengalihan'          => self::STATUS_PENGALIHAN_TIDAK,
            'created_at'                 => now(),
            'updated_at'                 => now(),
        ]);

        $this->update([
            'aktif'                      => false,
            'status_pengalihan'          => self::STATUS_PENGALIHAN_DIALIHKAN,
            'berat_aktual'               => $beratAktual,
            'target_kategori_pengalihan' => $kategori->nama,
            'target_kategori_id'         => $kategori->id,
            'produk_surplus_id'          => $surplus->id,
            'dialihkan_pada'             => now('Asia/Jakarta'),
            'dikonfirmasi_pada'          => now('Asia/Jakarta'),
            'catatan_pengalihan'         => $catatan,
        ]);

        return $surplus;
    }

    /**
     * Alihkan produk ini ke kategori tujuan secara manual.
     */
    public function alihkan(?string $kategoriTujuan = null, ?string $tipeTujuan = null): bool
    {
        if ($this->dialihkan_pada !== null) {
            return false;
        }

        $kategoriTujuanNama = $kategoriTujuan ?? $this->target_kategori_pengalihan;
        $katModel = null;
        if ($kategoriTujuanNama) {
            $katModel = Kategori::aktif()->where('nama', $kategoriTujuanNama)->first();
        }
        if (!$katModel) {
            $tujuan = PengalihanKategori::cariTujuan($this->kategori);
            $kategoriTujuanNama = $tujuan['kategori'];
            $katModel = Kategori::aktif()->where('nama', $kategoriTujuanNama)->first();
        }

        $tipe = $tipeTujuan ?? $katModel?->tipe ?? self::TIPE_OLAHAN_DAPUR;
        $kategoriId = $katModel?->id;

        $this->update([
            'kategori_asli'      => $this->kategoriAsli?->nama ?? $this->kategori,
            'kategori_asli_id'   => $this->kategori_asli_id ?? $this->kategori_id,
            'kategori'           => $katModel?->nama ?? $kategoriTujuanNama,
            'kategori_id'        => $kategoriId,
            'target_kategori_id' => $kategoriId,
            'tipe'               => $tipe,
            'dialihkan_pada'     => now('Asia/Jakarta'),
            'status_pengalihan'  => self::STATUS_PENGALIHAN_DIALIHKAN,
        ]);

        return true;
    }

    public function getGambarUrlAttribute(): ?string
    {
        if (empty($this->gambar)) {
            return null;
        }

        $gambar = trim($this->gambar);
        if (str_starts_with($gambar, 'http://') || str_starts_with($gambar, 'https://')) {
            return $gambar;
        }

        $path = ltrim($gambar, '/');

        // Gunakan route API langsung /api/foto/{path} agar dapat diakses tanpa bergantung symlink webserver
        try {
            $root = request()->root();
            if (!empty($root)) {
                return rtrim($root, '/') . '/api/foto/' . $path;
            }
        } catch (\Throwable $e) {}

        return url('api/foto/' . $path);
    }

    /** Bentuk JSON yang cocok dengan field BahanItem di Flutter. */
    public function toApi(?float $lat = null, ?float $lng = null, ?array $ringkasanToko = null): array
    {
        $m = $this->mitra;
        $jarak = null;

        if ($lat !== null && $lng !== null && $m?->latitude && $m?->longitude) {
            $jarak = round(
                self::haversine($lat, $lng, (float) $m->latitude, (float) $m->longitude),
                1
            );
        }

        $gambarUrl = $this->gambar_url;
        if ($ringkasanToko === null && $this->id_mitra) {
            $map = Ulasan::ringkasanPerMitra([(int) $this->id_mitra]);
            $ringkasanToko = $map[(int) $this->id_mitra] ?? ['rata_rata' => 0.0, 'jumlah' => 0];
        }
        $jumlahUlasan = (int) ($ringkasanToko['jumlah'] ?? 0);
        $ratingToko = $jumlahUlasan > 0 ? round((float) ($ringkasanToko['rata_rata'] ?? 0), 1) : 0.0;

        return [
            'id'                        => $this->id,
            'id_mitra'                  => $this->id_mitra,
            'nama'                      => $this->nama,
            'deskripsi'                 => $this->deskripsi,
            'aktif'                     => (bool) $this->aktif,
            'draf'                      => (bool) $this->draf,
            'penjual'                   => $m?->nama_usaha,
            'inisial'                   => $m?->inisial,
            'foto_toko'                 => $m?->fotoProfilUrl(),
            'alamat'                    => $m?->alamat,
            'tipe'                      => $this->tipe,
            'kategori'                  => $this->kategori,
            'skema_harga'               => $this->skema_harga ?? self::SKEMA_DISKON,
            'is_sedekah'                => ($this->skema_harga === self::SKEMA_SEDEKAH) || ((int) $this->harga === 0),
            'gambar'                    => $gambarUrl,
            'image_url'                 => $gambarUrl,
            'tag'                       => $this->tag,
            'harga'                     => $this->harga,
            'harga_asli'                => $this->harga_asli,
            'satuan'                    => in_array(strtolower((string) $this->satuan), ['/kg', 'kg', '/karung', 'karung', ''])
                ? '/paket'
                : $this->satuan,
            'stok'                      => $this->stok,
            'stok_paket'                => (int) ($this->stok_paket ?? $this->stok ?? 1),
            'porsi_per_paket'           => $this->porsi_per_paket !== null ? (int) $this->porsi_per_paket : null,
            'detail_isi_paket'          => $this->detail_isi_paket,
            'berat_kg'                  => $this->berat_kg,
            'rating'                    => $jumlahUlasan > 0 ? $ratingToko : round((float) ($this->rating ?? 0), 1),
            'rating_toko'               => $ratingToko,
            'jumlah_ulasan'             => $jumlahUlasan,
            'waktu'                     => $this->waktu_mulai && $this->waktu_selesai
                ? substr($this->waktu_mulai, 0, 5) . ' - ' . substr($this->waktu_selesai, 0, 5) . ' WIB'
                : null,
            'jarak_km'                  => $jarak,
            'kadaluarsa'                => $this->kadaluarsa
                ? Carbon::parse($this->kadaluarsa, 'Asia/Jakarta')->toIso8601String()
                : null,
            'kategori_asli'             => $this->kategori_asli,
            'dialihkan_pada'            => $this->dialihkan_pada
                ? Carbon::parse($this->dialihkan_pada, 'Asia/Jakarta')->toIso8601String()
                : null,
            'sudah_dialihkan'           => $this->dialihkan_pada !== null || $this->status_pengalihan === self::STATUS_PENGALIHAN_DIALIHKAN,
            'target_kategori_pengalihan' => $this->target_kategori_pengalihan,
            'bersedia_dialihkan'        => (bool) $this->bersedia_dialihkan,
            'perkiraan_berat_per_paket' => (float) ($this->perkiraan_berat_per_paket ?? 0),
            'status_pengalihan'         => $this->status_pengalihan ?? self::STATUS_PENGALIHAN_TIDAK,
            'berat_aktual'              => (float) ($this->berat_aktual ?? 0),
            'berat_sisa_kg'             => (float) ($this->berat_aktual ?? 0),
            'produk_surplus_id'         => $this->produk_surplus_id,
            'dikonfirmasi_pada'         => $this->dikonfirmasi_pada
                ? Carbon::parse($this->dikonfirmasi_pada, 'Asia/Jakarta')->toIso8601String()
                : null,
            'catatan_pengalihan'        => $this->catatan_pengalihan,
            'total_perkiraan_berat'     => $this->totalPerkiraanBeratSisa(),
        ];
    }

    public static function haversine($lat1, $lng1, $lat2, $lng2): float
    {
        $r = 6371;
        $dLat = deg2rad($lat2 - $lat1);
        $dLng = deg2rad($lng2 - $lng1);
        $a = sin($dLat / 2) ** 2
            + cos(deg2rad($lat1)) * cos(deg2rad($lat2)) * sin($dLng / 2) ** 2;

        return 2 * $r * asin(sqrt($a));
    }

    /** Menghitung jumlah kata pada teks (dipakai validasi detail isi paket). */
    public static function jumlahKata(?string $teks): int
    {
        $bersih = trim((string) $teks);
        if ($bersih === '') {
            return 0;
        }
        $kata = preg_split('/\s+/u', $bersih, -1, PREG_SPLIT_NO_EMPTY);
        return is_array($kata) ? count($kata) : 0;
    }

    /** Aturan validasi bersama untuk detail_isi_paket (maksimal 150 kata). */
    public static function aturanDetailIsiPaket(): array
    {
        return [
            'nullable',
            'string',
            function (string $attribute, mixed $value, \Closure $fail): void {
                if (self::jumlahKata((string) $value) > 150) {
                    $fail('Detail isi paket maksimal 150 kata.');
                }
            },
        ];
    }

    public function getIsAnomaliAttribute(): bool
    {
        return $this->harga > $this->harga_asli;
    }

    public function scopeAnomali($query)
    {
        return $query->whereColumn('harga', '>', 'harga_asli');
    }
}
