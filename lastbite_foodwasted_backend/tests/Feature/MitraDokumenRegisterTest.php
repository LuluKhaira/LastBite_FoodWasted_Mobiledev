<?php

namespace Tests\Feature;

use Illuminate\Database\Schema\Blueprint;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class MitraDokumenRegisterTest extends TestCase
{
    protected function setUp(): void
    {
        parent::setUp();

        Schema::dropIfExists('mitras');
        Schema::create('mitras', function (Blueprint $table) {
            $table->bigIncrements('id_mitra');
            $table->string('nama_usaha')->default('');
            $table->string('no_whatsapp')->unique();
            $table->string('otp')->nullable();
            $table->string('password')->nullable();
            $table->string('alamat')->nullable();
            $table->string('foto_ktp')->nullable();
            $table->string('foto_npwp')->nullable();
            $table->string('sertifikat_halal')->nullable();
            $table->string('status_verifikasi')->default('pending');
            $table->timestamps();
        });

        DB::table('mitras')->insert([
            'id_mitra'          => 1,
            'nama_usaha'        => 'Toko Uji',
            'no_whatsapp'       => '085924459704',
            'status_verifikasi' => 'verified',
            'created_at'        => now(),
            'updated_at'        => now(),
        ]);
    }

    public function test_set_documents_wajib_ktp_npwp_dan_halal(): void
    {
        Storage::fake('public');

        $gagal = $this->postJson('/api/mitra/set-documents', [
            'phone'    => '085924459704',
            'foto_ktp' => UploadedFile::fake()->image('ktp.jpg'),
        ]);

        $gagal->assertStatus(422)
            ->assertJsonValidationErrors(['foto_npwp', 'sertifikat_halal']);

        $berhasil = $this->post('/api/mitra/set-documents', [
            'phone'            => '085924459704',
            'foto_ktp'         => UploadedFile::fake()->image('ktp.jpg'),
            'foto_npwp'        => UploadedFile::fake()->image('npwp.png'),
            'sertifikat_halal' => UploadedFile::fake()->image('halal.jpg'),
        ], ['Accept' => 'application/json']);

        $berhasil->assertOk()
            ->assertJson(['success' => true]);

        $mitra = DB::table('mitras')->where('id_mitra', 1)->first();
        $this->assertSame('menunggu_verifikasi', $mitra->status_verifikasi);
        $this->assertNotEmpty($mitra->foto_ktp);
        $this->assertNotEmpty($mitra->foto_npwp);
        $this->assertNotEmpty($mitra->sertifikat_halal);
        Storage::disk('public')->assertExists($mitra->foto_ktp);
        Storage::disk('public')->assertExists($mitra->foto_npwp);
        Storage::disk('public')->assertExists($mitra->sertifikat_halal);
    }
}
