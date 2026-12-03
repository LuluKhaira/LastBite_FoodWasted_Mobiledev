<?php

namespace Database\Seeders;

use App\Models\Kategori;
use Illuminate\Database\Seeder;

class KategoriOlahanDapurSeeder extends Seeder
{
    public function run(): void
    {
        // Bila kategori lama masih bernama "Bahan & Olahan Dapur" dan belum ada "Olahan Dapur", ubah namanya langsung
        $lama = Kategori::where('nama', 'Bahan & Olahan Dapur')->first();
        $sudahAda = Kategori::where('nama', 'Olahan Dapur')->first();

        if ($lama && ! $sudahAda) {
            $lama->update([
                'nama'                => 'Olahan Dapur',
                'icon'                => $lama->icon ?: '🧺',
                'peringatan_sensitif' => true,
                'aktif'               => true,
            ]);
            return;
        }

        Kategori::updateOrCreate(
            ['nama' => 'Olahan Dapur'],
            [
                'tipe'                => 'dimakan',
                'icon'                => $sudahAda?->icon ?: ($lama?->icon ?: '🧺'),
                'urutan'              => $sudahAda?->urutan ?? (((int) Kategori::max('urutan')) + 1),
                'aktif'               => true,
                'peringatan_sensitif' => true,
            ]
        );
    }
}
