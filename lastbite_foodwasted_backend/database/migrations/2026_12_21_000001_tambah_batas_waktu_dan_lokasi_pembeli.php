<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('pesanans', function (Blueprint $table) {
            if (! Schema::hasColumn('pesanans', 'batas_respons')) {
                $table->dateTime('batas_respons')->nullable()->after('estimasi_menit');
            }
            if (! Schema::hasColumn('pesanans', 'diterima_pada')) {
                $table->dateTime('diterima_pada')->nullable()->after('batas_respons');
            }
            if (! Schema::hasColumn('pesanans', 'dibatalkan_pada')) {
                $table->dateTime('dibatalkan_pada')->nullable()->after('diambil_at');
            }
            if (! Schema::hasColumn('pesanans', 'alasan_batal')) {
                $table->string('alasan_batal', 255)->nullable()->after('dibatalkan_pada');
            }
        });

        if (! Schema::hasTable('lokasi_pembeli')) {
            Schema::create('lokasi_pembeli', function (Blueprint $table) {
                $table->id();
                $table->unsignedBigInteger('pesanan_id')->unique();
                $table->decimal('latitude', 10, 7)->nullable();
                $table->decimal('longitude', 10, 7)->nullable();
                $table->boolean('berbagi_lokasi')->default(false);
                $table->timestamp('diperbarui_pada')->nullable();
                $table->timestamps();

                $table->index('pesanan_id', 'idx_lokasi_pembeli_pesanan_id');
                $table->foreign('pesanan_id', 'fk_lokasi_pembeli_pesanan')
                    ->references('id')
                    ->on('pesanans')
                    ->onDelete('cascade');
            });
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('lokasi_pembeli');

        Schema::table('pesanans', function (Blueprint $table) {
            foreach (['alasan_batal', 'dibatalkan_pada', 'diterima_pada', 'batas_respons'] as $kolom) {
                if (Schema::hasColumn('pesanans', $kolom)) {
                    $table->dropColumn($kolom);
                }
            }
        });
    }
};
