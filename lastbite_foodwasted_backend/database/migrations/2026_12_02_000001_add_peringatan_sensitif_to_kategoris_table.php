<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('kategoris', function (Blueprint $table) {
            $table->boolean('peringatan_sensitif')->default(false)->after('aktif');
            $table->text('pesan_peringatan')->nullable()->after('peringatan_sensitif');
        });
    }

    public function down(): void
    {
        Schema::table('kategoris', function (Blueprint $table) {
            $table->dropColumn(['peringatan_sensitif', 'pesan_peringatan']);
        });
    }
};
