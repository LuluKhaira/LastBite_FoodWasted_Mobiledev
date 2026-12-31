<?php

namespace Tests\Feature;

use Illuminate\Database\Schema\Blueprint;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class MitraDokumenRegisterTest extends TestCase
{
    protected function setUp(): void
    {
        parent::setUp();

        Schema::dropIfExists('users');
        Schema::dropIfExists('mitras');

        Schema::create('users', function (Blueprint $table) {
            $table->id();
            $table->string('name')->default('');
            $table->string('no_hp')->nullable();
            $table->timestamp('no_hp_verified_at')->nullable();
            $table->timestamps();
        });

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

    public function test_register_phone_mengarahkan_menunggu_jika_belum_diverifikasi_admin(): void
    {
        Http::fake([
            'https://api.fonnte.com/send' => Http::response(['status' => true], 200),
        ]);

        // 1. Belum selesai daftar (status verified, password ada, belum unggah dokumen): lanjut OTP, BUKAN error sudah terdaftar
        DB::table('mitras')->where('id_mitra', 1)->update([
            'password'          => bcrypt('rahasia123'),
            'status_verifikasi' => 'verified',
        ]);
        $belumSelesai = $this->postJson('/api/mitra/register-phone', [
            'phone' => '6285924459704',
        ]);
        $belumSelesai->assertOk()->assertJson(['success' => true]);
        $this->assertArrayNotHasKey('action', $belumSelesai->json());

        // 2. Sudah kirim dokumen & menunggu verifikasi admin: arahkan ke layar menunggu
        DB::table('mitras')->where('id_mitra', 1)->update([
            'status_verifikasi' => 'menunggu_verifikasi',
        ]);
        $menunggu = $this->postJson('/api/mitra/register-phone', [
            'phone' => '6285924459704',
        ]);
        $menunggu->assertOk()->assertJson([
            'success' => true,
            'action'  => 'menunggu_verifikasi',
            'status'  => 'menunggu_verifikasi',
            'phone'   => '085924459704',
        ]);

        // 3. Sudah disetujui admin: barulah tampilkan pesan sudah terdaftar
        DB::table('mitras')->where('id_mitra', 1)->update([
            'status_verifikasi' => 'disetujui',
        ]);
        $disetujui = $this->postJson('/api/mitra/register-phone', [
            'phone' => '6285924459704',
        ]);
        $disetujui->assertStatus(422)
            ->assertJson([
                'success' => false,
                'message' => 'Nomor WhatsApp ini sudah terdaftar sebagai akun mitra. Silakan masuk di halaman Masuk.',
            ]);
    }
}
