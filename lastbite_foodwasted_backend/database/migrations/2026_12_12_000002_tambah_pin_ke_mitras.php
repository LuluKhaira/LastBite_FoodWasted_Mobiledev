<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (Schema::hasTable('mitras') && ! Schema::hasColumn('mitras', 'pin')) {
            Schema::table('mitras', function (Blueprint $table) {
                $table->string('pin')->nullable()->after('password');
            });
        }
    }

    public function down(): void
    {
        if (Schema::hasTable('mitras') && Schema::hasColumn('mitras', 'pin')) {
            Schema::table('mitras', function (Blueprint $table) {
                $table->dropColumn('pin');
            });
        }
    }
};
