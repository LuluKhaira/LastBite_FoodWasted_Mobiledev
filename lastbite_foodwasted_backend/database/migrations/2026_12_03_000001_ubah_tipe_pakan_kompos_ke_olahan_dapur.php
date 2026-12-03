<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        DB::transaction(function () {
            $now = now();

            // 1. Pastikan kategori "Olahan Dapur" ada dan bertipe 'olahan_dapur'
            $olahanDapur = DB::table('kategoris')
                ->whereRaw('LOWER(TRIM(nama)) = ?', ['olahan dapur'])
                ->first();

            if (! $olahanDapur) {
                $olahanDapurId = DB::table('kategoris')->insertGetId([
                    'nama'                => 'Olahan Dapur',
                    'tipe'                => 'olahan_dapur',
                    'icon'                => '🧺',
                    'tujuan_id'           => null,
                    'urutan'              => ((int) DB::table('kategoris')->max('urutan')) + 1,
                    'harga_per_kg'        => 5000,
                    'aktif'               => true,
                    'peringatan_sensitif' => true,
                    'created_at'          => $now,
                    'updated_at'          => $now,
                ]);
            } else {
                $olahanDapurId = $olahanDapur->id;
                DB::table('kategoris')
                    ->where('id', $olahanDapurId)
                    ->update([
                        'nama'                => 'Olahan Dapur',
                        'tipe'                => 'olahan_dapur',
                        'icon'                => $olahanDapur->icon ?: '🧺',
                        'tujuan_id'           => null,
                        'harga_per_kg'        => ((int) ($olahanDapur->harga_per_kg ?? 0)) > 0 ? $olahanDapur->harga_per_kg : 5000,
                        'aktif'               => true,
                        'peringatan_sensitif' => true,
                        'updated_at'          => $now,
                    ]);
            }

            // 2. Kumpulkan ID kategori lama bertipe pakan/kompos
            $oldIds = DB::table('kategoris')
                ->whereIn('tipe', ['pakan', 'kompos', 'ternak'])
                ->where('id', '!=', $olahanDapurId)
                ->pluck('id')
                ->all();

            // 3. Pindahkan semua produk pakan/kompos/ternak atau Olahan Dapur ke kategori & tipe olahan_dapur
            if (! empty($oldIds)) {
                DB::table('produks')
                    ->whereIn('kategori_id', $oldIds)
                    ->update([
                        'kategori_id' => $olahanDapurId,
                        'kategori'    => 'Olahan Dapur',
                        'tipe'        => 'olahan_dapur',
                        'updated_at'  => $now,
                    ]);

                DB::table('produks')
                    ->whereIn('kategori_asli_id', $oldIds)
                    ->update([
                        'kategori_asli_id' => $olahanDapurId,
                        'kategori_asli'    => 'Olahan Dapur',
                        'updated_at'       => $now,
                    ]);

                DB::table('produks')
                    ->whereIn('target_kategori_id', $oldIds)
                    ->update([
                        'target_kategori_id'         => $olahanDapurId,
                        'target_kategori_pengalihan' => 'Olahan Dapur',
                        'updated_at'                 => $now,
                    ]);

                // Arahkan tujuan_id kategori konsumsi manusia ke Olahan Dapur
                DB::table('kategoris')
                    ->whereIn('tujuan_id', $oldIds)
                    ->update([
                        'tujuan_id'  => $olahanDapurId,
                        'updated_at' => $now,
                    ]);
            }

            // Pastikan produk dengan tipe pakan/kompos/ternak atau kategori Olahan Dapur memakai tipe 'olahan_dapur'
            DB::table('produks')
                ->whereIn('tipe', ['pakan', 'kompos', 'ternak'])
                ->orWhere('kategori_id', $olahanDapurId)
                ->orWhereRaw('LOWER(TRIM(kategori)) = ?', ['olahan dapur'])
                ->update([
                    'kategori_id' => $olahanDapurId,
                    'kategori'    => 'Olahan Dapur',
                    'tipe'        => 'olahan_dapur',
                    'updated_at'  => $now,
                ]);

            // 4. Hapus kategori lama pakan/kompos agar tabel kategoris hanya memiliki tipe 'dimakan' & 'olahan_dapur'
            if (! empty($oldIds)) {
                DB::table('kategoris')->whereIn('id', $oldIds)->delete();
            }
        });
    }

    public function down(): void
    {
        // Tidak mengembalikan kategori pakan/kompos yang sudah digabung menjadi olahan_dapur.
    }
};
