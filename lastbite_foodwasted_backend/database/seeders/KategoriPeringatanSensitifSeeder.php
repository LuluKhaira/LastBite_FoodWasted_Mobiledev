<?php

namespace Database\Seeders;

use App\Models\Kategori;
use Illuminate\Database\Seeder;

class KategoriPeringatanSensitifSeeder extends Seeder
{
    public function run(): void
    {
        // Pastikan hanya ada satu kategori "Olahan Dapur" dengan emoji dan flag sensitif aktif
        $lama = Kategori::where('nama', 'Bahan & Olahan Dapur')->first();
        $olahan = Kategori::where('nama', 'Olahan Dapur')->first();

        if ($lama && ! $olahan) {
            $lama->update([
                'nama'                => 'Olahan Dapur',
                'tipe'                => 'olahan_dapur',
                'icon'                => $lama->icon ?: '🧺',
                'peringatan_sensitif' => true,
                'aktif'               => true,
            ]);
            return;
        }

        Kategori::updateOrCreate(
            ['nama' => 'Olahan Dapur'],
            [
                'tipe'                => 'olahan_dapur',
                'icon'                => $olahan?->icon ?: ($lama?->icon ?: '🧺'),
                'urutan'              => $olahan?->urutan ?? (((int) Kategori::max('urutan')) + 1),
                'aktif'               => true,
                'peringatan_sensitif' => true,
            ]
        );
    }
}
