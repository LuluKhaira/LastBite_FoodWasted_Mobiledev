<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (Schema::hasTable('ulasans')) {
            return;
        }

        Schema::create('ulasans', function (Blueprint $table) {
            $table->id();
            $table->unsignedBigInteger('id_pesanan')->unique();
            $table->unsignedBigInteger('id_pengguna')->index();
            $table->unsignedBigInteger('id_mitra')->index();
            $table->unsignedTinyInteger('rating');
            $table->text('komentar')->nullable();
            $table->string('foto')->nullable();
            $table->boolean('tampilkan_nama')->default(false);
            $table->timestamps();

            $table->foreign('id_pesanan')->references('id')->on('pesanans')->cascadeOnDelete();
            $table->foreign('id_pengguna')->references('id')->on('users')->cascadeOnDelete();
            $table->foreign('id_mitra')->references('id_mitra')->on('mitras')->cascadeOnDelete();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('ulasans');
    }
};
