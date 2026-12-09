<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (Schema::hasTable('mitras') && ! Schema::hasColumn('mitras', 'deskripsi')) {
            Schema::table('mitras', function (Blueprint $table) {
                $table->text('deskripsi')->nullable()->after('alamat');
            });
        }

        if (Schema::hasTable('ulasans') && ! Schema::hasColumn('ulasans', 'balasan_penjual')) {
            Schema::table('ulasans', function (Blueprint $table) {
                $table->text('balasan_penjual')->nullable()->after('komentar');
            });
        }
    }

    public function down(): void
    {
        if (Schema::hasTable('mitras') && Schema::hasColumn('mitras', 'deskripsi')) {
            Schema::table('mitras', function (Blueprint $table) {
                $table->dropColumn('deskripsi');
            });
        }

        if (Schema::hasTable('ulasans') && Schema::hasColumn('ulasans', 'balasan_penjual')) {
            Schema::table('ulasans', function (Blueprint $table) {
                $table->dropColumn('balasan_penjual');
            });
        }
    }
};
