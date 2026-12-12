<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (Schema::hasTable('mitras') && ! Schema::hasColumn('mitras', 'pengaturan_notifikasi')) {
            Schema::table('mitras', function (Blueprint $table) {
                $table->json('pengaturan_notifikasi')->nullable()->after('jam_operasional');
            });
        }
    }

    public function down(): void
    {
        if (Schema::hasTable('mitras') && Schema::hasColumn('mitras', 'pengaturan_notifikasi')) {
            Schema::table('mitras', function (Blueprint $table) {
                $table->dropColumn('pengaturan_notifikasi');
            });
        }
    }
};
