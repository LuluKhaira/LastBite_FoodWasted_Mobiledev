<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (Schema::hasTable('mitras') && ! Schema::hasColumn('mitras', 'foto_profil')) {
            Schema::table('mitras', function (Blueprint $table) {
                $table->string('foto_profil')->nullable()->after('inisial');
            });
        }
    }

    public function down(): void
    {
        if (Schema::hasTable('mitras') && Schema::hasColumn('mitras', 'foto_profil')) {
            Schema::table('mitras', function (Blueprint $table) {
                $table->dropColumn('foto_profil');
            });
        }
    }
};
