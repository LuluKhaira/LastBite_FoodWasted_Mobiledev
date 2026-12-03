<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        DB::transaction(function () {
            $now = now();

            $pertahankan = DB::table('kategoris')
                ->where('nama', 'Bahan & Olahan Dapur')
                ->first();

            $duplikat = DB::table('kategoris')
                ->where('nama', 'Olahan Dapur')
                ->first();

            // Jika kedua kategori kembar ada, gabungkan ke $pertahankan (yang punya emoji)
            if ($pertahankan && $duplikat && $pertahankan->id !== $duplikat->id) {
                // 1. Pindahkan semua relasi produk dari kategori duplikat ke kategori yang dipertahankan
                DB::table('produks')
                    ->where('kategori_id', $duplikat->id)
                    ->update([
                        'kategori_id' => $pertahankan->id,
                        'kategori'    => 'Olahan Dapur',
                    ]);

                DB::table('produks')
                    ->where('kategori_asli_id', $duplikat->id)
                    ->update([
                        'kategori_asli_id' => $pertahankan->id,
                        'kategori_asli'    => 'Olahan Dapur',
                    ]);

                DB::table('produks')
                    ->where('target_kategori_id', $duplikat->id)
                    ->update([
                        'target_kategori_id'         => $pertahankan->id,
                        'target_kategori_pengalihan' => 'Olahan Dapur',
                    ]);

                // Pindahkan jika ada kategori lain yang menunjuk ke duplikat sebagai tujuan pengalihan
                DB::table('kategoris')
                    ->where('tujuan_id', $duplikat->id)
                    ->update(['tujuan_id' => $pertahankan->id]);

                // 2. Hapus kategori duplikat jika sudah aman dari relasi; bila masih terkendala FK, nonaktifkan
                $masihDipakai = DB::table('produks')
                    ->where('kategori_id', $duplikat->id)
                    ->orWhere('kategori_asli_id', $duplikat->id)
                    ->orWhere('target_kategori_id', $duplikat->id)
                    ->exists()
                    || DB::table('kategoris')->where('tujuan_id', $duplikat->id)->exists();

                if ($masihDipakai) {
                    DB::table('kategoris')
                        ->where('id', $duplikat->id)
                        ->update(['aktif' => false, 'updated_at' => $now]);
                } else {
                    DB::table('kategoris')
                        ->where('id', $duplikat->id)
                        ->delete();
                }

                // 3. Perbarui teks kategori pada produk yang memakai kategori dipertahankan
                DB::table('produks')
                    ->where('kategori_id', $pertahankan->id)
                    ->orWhere('kategori', 'Bahan & Olahan Dapur')
                    ->update(['kategori' => 'Olahan Dapur']);

                DB::table('produks')
                    ->where('kategori_asli_id', $pertahankan->id)
                    ->orWhere('kategori_asli', 'Bahan & Olahan Dapur')
                    ->update(['kategori_asli' => 'Olahan Dapur']);

                DB::table('produks')
                    ->where('target_kategori_id', $pertahankan->id)
                    ->orWhere('target_kategori_pengalihan', 'Bahan & Olahan Dapur')
                    ->update(['target_kategori_pengalihan' => 'Olahan Dapur']);

                // 4. Ubah nama kategori yang dipertahankan menjadi "Olahan Dapur" dengan emoji & flag sensitif
                DB::table('kategoris')
                    ->where('id', $pertahankan->id)
                    ->update([
                        'nama'                => 'Olahan Dapur',
                        'icon'                => $pertahankan->icon ?: '🧺',
                        'peringatan_sensitif' => true,
                        'pesan_peringatan'    => $pertahankan->pesan_peringatan ?: $duplikat->pesan_peringatan,
                        'aktif'               => true,
                        'updated_at'          => $now,
                    ]);

                return;
            }

            // Jika hanya "Bahan & Olahan Dapur" yang ada
            if ($pertahankan && !$duplikat) {
                DB::table('produks')
                    ->where('kategori_id', $pertahankan->id)
                    ->orWhere('kategori', 'Bahan & Olahan Dapur')
                    ->update(['kategori' => 'Olahan Dapur']);

                DB::table('produks')
                    ->where('kategori_asli_id', $pertahankan->id)
                    ->orWhere('kategori_asli', 'Bahan & Olahan Dapur')
                    ->update(['kategori_asli' => 'Olahan Dapur']);

                DB::table('kategoris')
                    ->where('id', $pertahankan->id)
                    ->update([
                        'nama'                => 'Olahan Dapur',
                        'icon'                => $pertahankan->icon ?: '🧺',
                        'peringatan_sensitif' => true,
                        'aktif'               => true,
                        'updated_at'          => $now,
                    ]);

                return;
            }

            // Jika hanya "Olahan Dapur" yang sudah ada (mis. migration dijalankan ulang)
            if ($duplikat) {
                DB::table('kategoris')
                    ->where('id', $duplikat->id)
                    ->update([
                        'tipe'                => 'dimakan',
                        'icon'                => $duplikat->icon ?: '🧺',
                        'peringatan_sensitif' => true,
                        'aktif'               => true,
                        'updated_at'          => $now,
                    ]);

                return;
            }

            // Jika belum ada keduanya
            DB::table('kategoris')->insert([
                'nama'                => 'Olahan Dapur',
                'tipe'                => 'dimakan',
                'icon'                => '🧺',
                'urutan'              => ((int) DB::table('kategoris')->max('urutan')) + 1,
                'aktif'               => true,
                'peringatan_sensitif' => true,
                'created_at'          => $now,
                'updated_at'          => $now,
            ]);
        });
    }

    public function down(): void
    {
        // Penggabungan kategori duplikat bersifat aman/idempoten dan tidak mengembalikan baris duplikat.
    }
};
