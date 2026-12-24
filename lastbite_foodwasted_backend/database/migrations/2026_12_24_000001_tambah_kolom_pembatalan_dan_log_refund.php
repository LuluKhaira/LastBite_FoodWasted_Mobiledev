<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('pesanans', function (Blueprint $table) {
            if (! Schema::hasColumn('pesanans', 'sumber_batal')) {
                $table->string('sumber_batal', 20)->nullable()->after('alasan_batal');
            }
            if (! Schema::hasColumn('pesanans', 'stok_dikembalikan_pada')) {
                $table->timestamp('stok_dikembalikan_pada')->nullable()->after('sumber_batal');
            }
            if (! Schema::hasColumn('pesanans', 'refund_key')) {
                $table->string('refund_key', 80)->nullable()->unique()->after('stok_dikembalikan_pada');
            }
            if (! Schema::hasColumn('pesanans', 'refund_status')) {
                $table->string('refund_status', 30)->nullable()->after('refund_key');
            }
            if (! Schema::hasColumn('pesanans', 'refund_diproses_pada')) {
                $table->timestamp('refund_diproses_pada')->nullable()->after('refund_status');
            }
        });

        if (! Schema::hasTable('pembayaran_refund_logs')) {
            Schema::create('pembayaran_refund_logs', function (Blueprint $table) {
                $table->id();
                $table->unsignedBigInteger('pesanan_id')->unique();
                $table->string('midtrans_order_id', 100)->nullable();
                $table->string('refund_key', 80)->nullable();
                $table->string('metode', 40)->nullable();
                $table->unsignedInteger('nominal')->default(0);
                $table->string('status', 30)->default('pending_retry'); // pending_retry | berhasil | manual
                $table->unsignedTinyInteger('jumlah_percobaan')->default(0);
                $table->text('pesan_error')->nullable();
                $table->timestamp('terakhir_dicoba_at')->nullable();
                $table->timestamp('percobaan_berikutnya_at')->nullable()->index();
                $table->timestamps();

                $table->foreign('pesanan_id')
                    ->references('id')
                    ->on('pesanans')
                    ->onDelete('cascade');
            });
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('pembayaran_refund_logs');

        Schema::table('pesanans', function (Blueprint $table) {
            if (Schema::hasColumn('pesanans', 'refund_key')) {
                $table->dropUnique(['refund_key']);
            }
            foreach (['refund_diproses_pada', 'refund_status', 'refund_key', 'stok_dikembalikan_pada', 'sumber_batal'] as $kolom) {
                if (Schema::hasColumn('pesanans', $kolom)) {
                    $table->dropColumn($kolom);
                }
            }
        });
    }
};
