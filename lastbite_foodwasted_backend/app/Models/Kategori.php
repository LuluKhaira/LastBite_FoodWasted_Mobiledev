<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Validation\ValidationException;

class Kategori extends Model
{
    public const TIPE = ['dimakan', 'olahan_dapur'];
    public const MAX_AKTIF_PER_TIPE = 5;

    public static function labelTipe(string $tipe): string
    {
        return $tipe === 'olahan_dapur' ? 'Olahan Dapur' : 'Konsumsi Manusia';
    }

    public static function jumlahAktifPerTipe(string $tipe, ?int $ignoreId = null): int
    {
        return static::where('aktif', true)
            ->where('tipe', $tipe)
            ->when($ignoreId !== null, fn ($q) => $q->where('id', '!=', $ignoreId))
            ->count();
    }

    protected $guarded = [];

    protected $casts = [
        'aktif'               => 'boolean',
        'peringatan_sensitif' => 'boolean',
        'harga_per_kg'        => 'integer',
    ];

    /** Kategori tujuan pengalihan (untuk kategori bertipe dimakan). */
    public function tujuan()
    {
        return $this->belongsTo(self::class, 'tujuan_id');
    }

    public function produks()
    {
        return $this->hasMany(Produk::class, 'kategori_id');
    }

    public function scopeAktif($query)
    {
        return $query->where('aktif', true);
    }

    public function scopeTujuanPengalihan($query)
    {
        return $query->where('aktif', true)
            ->where('tipe', 'olahan_dapur');
    }

    public function hasValidHarga(): bool
    {
        return $this->harga_per_kg !== null && $this->harga_per_kg > 0;
    }

    protected static function booted(): void
    {
        static::saving(function (Kategori $kategori) {
            if (
                $kategori->aktif
                && (! $kategori->exists || $kategori->isDirty('aktif') || $kategori->isDirty('tipe'))
            ) {
                $terpakai = static::jumlahAktifPerTipe(
                    (string) $kategori->tipe,
                    $kategori->exists ? (int) $kategori->id : null
                );
                if ($terpakai >= self::MAX_AKTIF_PER_TIPE) {
                    $label = self::labelTipe((string) $kategori->tipe);
                    throw ValidationException::withMessages([
                        'tipe' => "Kategori {$label} sudah mencapai batas maksimal " . self::MAX_AKTIF_PER_TIPE . '.',
                    ]);
                }
            }
        });

        static::deleting(function (Kategori $kategori) {
            $dipakai = \Illuminate\Support\Facades\DB::table('produks')
                ->where('kategori_id', $kategori->id)
                ->orWhere('kategori_asli_id', $kategori->id)
                ->orWhere('target_kategori_id', $kategori->id)
                ->exists();

            if ($dipakai) {
                throw new \Exception("Kategori \"{$kategori->nama}\" tidak dapat dihapus karena masih digunakan oleh produk.");
            }

            if (static::where('tujuan_id', $kategori->id)->exists()) {
                throw new \Exception("Kategori \"{$kategori->nama}\" tidak dapat dihapus karena masih dijadikan tujuan pengalihan oleh kategori lain.");
            }
        });
    }
}
