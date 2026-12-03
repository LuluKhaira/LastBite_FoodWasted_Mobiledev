<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        DB::transaction(function () {
            $now = now();

            // 1. Ganti seluruh satuan /kg, kg, /karung, karung menjadi /paket
            DB::table('produks')
                ->where(function ($q) {
                    $q->whereNull('satuan')
                        ->orWhereRaw("LOWER(TRIM(satuan)) IN ('', '/kg', 'kg', '/karung', 'karung')");
                })
                ->update([
                    'satuan'     => '/paket',
                    'updated_at' => $now,
                ]);

            // 2. Nonaktifkan flag pengalihan pada produk yang belum dialihkan
            DB::table('produks')
                ->where(function ($q) {
                    $q->where('bersedia_dialihkan', true)
                        ->orWhereIn('status_pengalihan', ['akan_dialihkan', 'menunggu', 'menunggu_konfirmasi']);
                })
                ->update([
                    'bersedia_dialihkan'         => false,
                    'status_pengalihan'          => 'tidak_dialihkan',
                    'target_kategori_pengalihan' => null,
                    'target_kategori_id'         => null,
                    'perkiraan_berat_per_paket'  => null,
                    'updated_at'                 => $now,
                ]);
        });
    }

    public function down(): void
    {
        // Tidak mengembalikan satuan kg/karung atau pengalihan yang sudah dihapus.
    }
};
