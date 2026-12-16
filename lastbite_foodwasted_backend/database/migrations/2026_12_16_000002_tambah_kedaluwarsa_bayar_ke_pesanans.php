<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('pesanans', function (Blueprint $table) {
            if (! Schema::hasColumn('pesanans', 'bayar_kedaluwarsa_at')) {
                $table->timestamp('bayar_kedaluwarsa_at')->nullable()->after('status_bayar');
            }
            if (! Schema::hasColumn('pesanans', 'snap_redirect_url')) {
                $table->text('snap_redirect_url')->nullable()->after('bayar_kedaluwarsa_at');
            }
        });
    }

    public function down(): void
    {
        Schema::table('pesanans', function (Blueprint $table) {
            $drop = [];
            if (Schema::hasColumn('pesanans', 'bayar_kedaluwarsa_at')) {
                $drop[] = 'bayar_kedaluwarsa_at';
            }
            if (Schema::hasColumn('pesanans', 'snap_redirect_url')) {
                $drop[] = 'snap_redirect_url';
            }
            if ($drop !== []) {
                $table->dropColumn($drop);
            }
        });
    }
};
