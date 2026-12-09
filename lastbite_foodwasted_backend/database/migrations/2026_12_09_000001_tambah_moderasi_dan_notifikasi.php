<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (Schema::hasTable('users')) {
            Schema::table('users', function (Blueprint $table) {
                if (! Schema::hasColumn('users', 'jumlah_peringatan')) {
                    $table->unsignedInteger('jumlah_peringatan')->default(0)->after('no_hp_verified_at');
                }
                if (! Schema::hasColumn('users', 'diblokir_sampai')) {
                    $table->timestamp('diblokir_sampai')->nullable()->after('jumlah_peringatan');
                }
            });
        }

        if (Schema::hasTable('mitras')) {
            Schema::table('mitras', function (Blueprint $table) {
                if (! Schema::hasColumn('mitras', 'jumlah_peringatan')) {
                    $table->unsignedInteger('jumlah_peringatan')->default(0)->after('status_verifikasi');
                }
                if (! Schema::hasColumn('mitras', 'dinonaktifkan_sampai')) {
                    $table->timestamp('dinonaktifkan_sampai')->nullable()->after('jumlah_peringatan');
                }
            });
        }

        if (! Schema::hasTable('notifikasis')) {
            Schema::create('notifikasis', function (Blueprint $table) {
                $table->id();
                $table->string('penerima_tipe', 20); // 'pelanggan' | 'mitra'
                $table->unsignedBigInteger('penerima_id');
                $table->string('judul');
                $table->text('pesan');
                $table->string('jenis', 50)->nullable();
                $table->boolean('is_peringatan')->default(false);
                $table->boolean('menambah_pelanggaran')->default(false);
                $table->string('referensi_tipe', 30)->nullable();
                $table->unsignedBigInteger('referensi_id')->nullable();
                $table->timestamp('dibaca_pada')->nullable();
                $table->timestamps();

                $table->index(['penerima_tipe', 'penerima_id', 'created_at'], 'idx_notif_penerima');
            });
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('notifikasis');

        if (Schema::hasTable('mitras')) {
            Schema::table('mitras', function (Blueprint $table) {
                foreach (['dinonaktifkan_sampai', 'jumlah_peringatan'] as $col) {
                    if (Schema::hasColumn('mitras', $col)) {
                        $table->dropColumn($col);
                    }
                }
            });
        }

        if (Schema::hasTable('users')) {
            Schema::table('users', function (Blueprint $table) {
                foreach (['diblokir_sampai', 'jumlah_peringatan'] as $col) {
                    if (Schema::hasColumn('users', $col)) {
                        $table->dropColumn($col);
                    }
                }
            });
        }
    }
};
