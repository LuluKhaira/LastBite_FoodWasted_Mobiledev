<?php

namespace App\Models;

class PengalihanKategori
{
    /**
     * Cadangan bila tabel kategoris belum ada / kosong.
     * Sumber utama sekarang tabel kategoris (diatur admin).
     */
    public const MAP = [
        'Roti & Pastry'        => ['tipe' => 'olahan_dapur', 'kategori' => 'Olahan Dapur'],
        'Roti Tawar'           => ['tipe' => 'olahan_dapur', 'kategori' => 'Olahan Dapur'],
        'Siap Santap'          => ['tipe' => 'olahan_dapur', 'kategori' => 'Olahan Dapur'],
        'Sayur & Buah'         => ['tipe' => 'olahan_dapur', 'kategori' => 'Olahan Dapur'],
        'Bahan Olahan'         => ['tipe' => 'olahan_dapur', 'kategori' => 'Olahan Dapur'],
        'Bahan & Olahan Dapur' => ['tipe' => 'olahan_dapur', 'kategori' => 'Olahan Dapur'],
        'Olahan Dapur'         => ['tipe' => 'olahan_dapur', 'kategori' => 'Olahan Dapur'],
    ];

    /** Cari tujuan berdasarkan kategori asal (fallback ke default Olahan Dapur). */
    public static function cariTujuan(string $kategoriAsal): array
    {
        try {
            $tujuan = Kategori::with('tujuan')->where('nama', $kategoriAsal)->first()?->tujuan;
            if ($tujuan) {
                return [
                    'tipe'         => $tujuan->tipe,
                    'kategori'     => $tujuan->nama,
                    'harga_per_kg' => (int) ($tujuan->harga_per_kg ?? 0),
                ];
            }
        } catch (\Throwable $e) {
            // tabel kategoris belum dimigrasi: pakai cadangan di bawah
        }

        $fallback = self::MAP[$kategoriAsal] ?? ['tipe' => 'olahan_dapur', 'kategori' => Produk::KATEGORI_EXPIRED];
        return array_merge($fallback, ['harga_per_kg' => 5000]);
    }

    /** Tipe (pakan/kompos) dari sebuah kategori tujuan, null bila tidak dikenal. */
    public static function tipeUntuk(string $kategori): ?string
    {
        try {
            $tipe = Kategori::where('nama', $kategori)->value('tipe');
            if ($tipe) {
                return $tipe;
            }
        } catch (\Throwable $e) {
        }

        foreach (self::semuaTujuan() as $t) {
            if ($t['kategori'] === $kategori) {
                return $t['tipe'];
            }
        }

        return null;
    }

    /** Daftar semua kategori tujuan olahan dapur untuk dropdown Flutter. */
    public static function semuaTujuan(): array
    {
        try {
            $rows = Kategori::aktif()
                ->where('tipe', 'olahan_dapur')
                ->orderBy('urutan')->orderBy('nama')
                ->get(['id', 'nama', 'tipe', 'harga_per_kg']);

            if ($rows->isNotEmpty()) {
                return $rows->map(fn ($k) => [
                    'id'           => $k->id,
                    'tipe'         => $k->tipe,
                    'kategori'     => $k->nama,
                    'harga_per_kg' => (int) ($k->harga_per_kg ?? 0),
                ])->all();
            }
        } catch (\Throwable $e) {
        }

        return [
            ['id' => 9, 'tipe' => 'olahan_dapur', 'kategori' => 'Olahan Dapur', 'harga_per_kg' => 5000],
        ];
    }
}
