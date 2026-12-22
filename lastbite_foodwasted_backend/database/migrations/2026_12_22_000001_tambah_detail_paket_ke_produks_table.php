<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('produks', function (Blueprint $table) {
            if (! Schema::hasColumn('produks', 'stok_paket')) {
                $table->unsignedInteger('stok_paket')->default(1)->after('stok');
            }
            if (! Schema::hasColumn('produks', 'porsi_per_paket')) {
                $table->unsignedSmallInteger('porsi_per_paket')->nullable()->after('stok_paket');
            }
            if (! Schema::hasColumn('produks', 'detail_isi_paket')) {
                $table->text('detail_isi_paket')->nullable()->after('porsi_per_paket');
            }
        });

        DB::statement('UPDATE produks SET stok_paket = GREATEST(1, COALESCE(NULLIF(stok, 0), kuota, 1)) WHERE stok_paket IS NULL OR stok_paket < 1');
    }

    public function down(): void
    {
        Schema::table('produks', function (Blueprint $table) {
            $cols = array_values(array_filter([
                Schema::hasColumn('produks', 'detail_isi_paket') ? 'detail_isi_paket' : null,
                Schema::hasColumn('produks', 'porsi_per_paket') ? 'porsi_per_paket' : null,
                Schema::hasColumn('produks', 'stok_paket') ? 'stok_paket' : null,
            ]));
            if (! empty($cols)) {
                $table->dropColumn($cols);
            }
        });
    }
};
