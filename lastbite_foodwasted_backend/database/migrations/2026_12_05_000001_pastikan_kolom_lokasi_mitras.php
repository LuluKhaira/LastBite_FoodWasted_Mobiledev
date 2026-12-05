<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('mitras', function (Blueprint $table) {
            if (! Schema::hasColumn('mitras', 'alamat')) {
                $table->text('alamat')->nullable()->after('no_whatsapp');
            }
            if (! Schema::hasColumn('mitras', 'latitude')) {
                $table->decimal('latitude', 10, 7)->nullable()->after('alamat');
            }
            if (! Schema::hasColumn('mitras', 'longitude')) {
                $table->decimal('longitude', 10, 7)->nullable()->after('latitude');
            }
            if (! Schema::hasColumn('mitras', 'lokasi_diperbarui_pada')) {
                $table->timestamp('lokasi_diperbarui_pada')->nullable()->after('longitude');
            }
        });
    }

    public function down(): void
    {
        Schema::table('mitras', function (Blueprint $table) {
            if (Schema::hasColumn('mitras', 'lokasi_diperbarui_pada')) {
                $table->dropColumn('lokasi_diperbarui_pada');
            }
        });
    }
};
