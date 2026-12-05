<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (! Schema::hasTable('ulasans')) {
            return;
        }

        Schema::table('ulasans', function (Blueprint $table) {
            if (! Schema::hasColumn('ulasans', 'tag')) {
                $table->json('tag')->nullable()->after('komentar');
            }

            $table->dropForeign(['id_mitra']);
        });

        Schema::table('ulasans', function (Blueprint $table) {
            $table->unsignedBigInteger('id_mitra')->nullable()->change();
            $table->foreign('id_mitra')
                ->references('id_mitra')
                ->on('mitras')
                ->nullOnDelete();
        });
    }

    public function down(): void
    {
        if (! Schema::hasTable('ulasans')) {
            return;
        }

        Schema::table('ulasans', function (Blueprint $table) {
            if (Schema::hasColumn('ulasans', 'tag')) {
                $table->dropColumn('tag');
            }
        });
    }
};
