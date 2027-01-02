<?php

namespace Tests\Feature;

use App\Models\Mitra;
use App\Models\Notifikasi;
use App\Models\PembayaranRefundLog;
use App\Models\Pesanan;
use App\Models\Produk;
use App\Models\User;
use App\Services\MidtransGateway;
use App\Services\PembatalanPesananService;
use App\Services\PembayaranRefundService;
use Carbon\Carbon;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Schema;
use Laravel\Sanctum\Sanctum;
use Mockery;
use Tests\TestCase;

class PembatalanPesananTest extends TestCase
{
    protected function setUp(): void
    {
        parent::setUp();

        config(['services.midtrans.server_key' => 'test-server-key']);

        Schema::dropIfExists('pembayaran_refund_logs');
        Schema::dropIfExists('lokasi_pembeli');
        Schema::dropIfExists('notifikasis');
        Schema::dropIfExists('ulasans');
        Schema::dropIfExists('pesanans');
        Schema::dropIfExists('produks');
        Schema::dropIfExists('mitras');
        Schema::dropIfExists('users');

        Schema::create('users', function (Blueprint $table) {
            $table->id();
            $table->string('name');
            $table->string('nama_pengguna')->nullable();
            $table->string('email')->nullable();
            $table->string('no_hp')->nullable();
            $table->string('foto_profil')->nullable();
            $table->string('password')->nullable();
            $table->unsignedInteger('jumlah_peringatan')->default(0);
            $table->timestamp('diblokir_sampai')->nullable();
            $table->timestamps();
        });

        Schema::create('mitras', function (Blueprint $table) {
            $table->bigIncrements('id_mitra');
            $table->string('nama_usaha');
            $table->string('inisial')->nullable();
            $table->string('no_whatsapp')->nullable();
            $table->string('alamat')->nullable();
            $table->string('foto_profil')->nullable();
            $table->string('status_verifikasi')->default('disetujui');
            $table->unsignedInteger('jumlah_peringatan')->default(0);
            $table->timestamp('dinonaktifkan_sampai')->nullable();
            $table->decimal('latitude', 10, 7)->nullable();
            $table->decimal('longitude', 10, 7)->nullable();
            $table->timestamps();
        });

        Schema::create('produks', function (Blueprint $table) {
            $table->id();
            $table->unsignedBigInteger('id_mitra');
            $table->string('nama');
            $table->string('tipe')->default('dimakan');
            $table->string('kategori')->default('Makanan');
            $table->string('skema_harga')->default('diskon');
            $table->string('gambar')->nullable();
            $table->unsignedInteger('harga')->default(10000);
            $table->unsignedInteger('harga_asli')->default(20000);
            $table->unsignedInteger('stok')->default(10);
            $table->decimal('berat_kg', 8, 2)->default(1.0);
            $table->timestamp('kadaluarsa')->nullable();
            $table->boolean('aktif')->default(true);
            $table->boolean('draf')->default(false);
            $table->timestamps();
        });

        Schema::create('pesanans', function (Blueprint $table) {
            $table->id();
            $table->string('kode')->unique();
            $table->unsignedBigInteger('user_id');
            $table->unsignedBigInteger('produk_id');
            $table->unsignedBigInteger('id_mitra');
            $table->string('penjual')->default('Toko Uji');
            $table->string('inisial')->default('TU');
            $table->string('alamat')->nullable();
            $table->string('produk')->default('Paket Uji');
            $table->string('skema_harga')->default('diskon');
            $table->string('gambar')->nullable();
            $table->unsignedInteger('qty')->default(2);
            $table->unsignedInteger('harga_satuan')->default(10000);
            $table->unsignedInteger('biaya_layanan')->default(2000);
            $table->unsignedInteger('total')->default(22000);
            $table->string('metode')->default('QRIS');
            $table->string('status')->default('menunggu');
            $table->string('status_bayar')->default('lunas');
            $table->string('midtrans_order_id')->nullable();
            $table->string('kode_ambil')->nullable();
            $table->integer('estimasi_menit')->default(20);
            $table->decimal('makanan', 8, 2)->default(1.0);
            $table->decimal('co2', 8, 2)->default(2.5);
            $table->string('sumber_batal', 30)->nullable();
            $table->text('alasan_batal')->nullable();
            $table->timestamp('diterima_pada')->nullable();
            $table->timestamp('dibatalkan_pada')->nullable();
            $table->timestamp('stok_dikembalikan_pada')->nullable();
            $table->string('refund_key', 100)->nullable()->unique();
            $table->string('refund_status', 30)->nullable();
            $table->timestamp('refund_diproses_pada')->nullable();
            $table->timestamp('batas_respons')->nullable();
            $table->timestamp('siap_at')->nullable();
            $table->timestamp('batas_ambil')->nullable();
            $table->timestamp('bayar_kedaluwarsa_at')->nullable();
            $table->timestamps();
        });

        Schema::create('ulasans', function (Blueprint $table) {
            $table->id();
            $table->unsignedBigInteger('id_pesanan');
            $table->unsignedBigInteger('id_pengguna');
            $table->unsignedBigInteger('id_mitra');
            $table->tinyInteger('rating')->default(5);
            $table->timestamps();
        });

        Schema::create('notifikasis', function (Blueprint $table) {
            $table->id();
            $table->string('penerima_tipe');
            $table->unsignedBigInteger('penerima_id');
            $table->string('judul');
            $table->text('pesan');
            $table->string('jenis')->default('info');
            $table->boolean('is_peringatan')->default(false);
            $table->boolean('menambah_pelanggaran')->default(false);
            $table->string('referensi_tipe')->nullable();
            $table->unsignedBigInteger('referensi_id')->nullable();
            $table->timestamp('dibaca_pada')->nullable();
            $table->timestamps();
        });

        Schema::create('lokasi_pembeli', function (Blueprint $table) {
            $table->id();
            $table->unsignedBigInteger('pesanan_id');
            $table->timestamps();
        });

        Schema::create('pembayaran_refund_logs', function (Blueprint $table) {
            $table->id();
            $table->unsignedBigInteger('pesanan_id')->unique();
            $table->string('midtrans_order_id', 100)->nullable();
            $table->string('refund_key', 80)->nullable();
            $table->string('metode', 40)->nullable();
            $table->unsignedInteger('nominal')->default(0);
            $table->string('status', 30)->default('pending_retry');
            $table->unsignedTinyInteger('jumlah_percobaan')->default(0);
            $table->text('pesan_error')->nullable();
            $table->timestamp('terakhir_dicoba_at')->nullable();
            $table->timestamp('percobaan_berikutnya_at')->nullable();
            $table->timestamps();
        });
    }

    protected function tearDown(): void
    {
        Mockery::close();
        Carbon::setTestNow();
        parent::tearDown();
    }

    private function buatDataDasar(array $overridePesanan = [], array $overrideProduk = []): array
    {
        $user = User::create([
            'name'          => 'Puja Pembeli',
            'nama_pengguna' => 'puja_uji',
            'no_hp'         => '081111111111',
        ]);

        $mitra = Mitra::create([
            'nama_usaha'        => 'Toko Uji',
            'inisial'           => 'TU',
            'no_whatsapp'       => '082222222222',
            'alamat'            => 'Jl. Uji No. 1',
            'status_verifikasi' => 'disetujui',
        ]);

        $produk = Produk::create(array_merge([
            'id_mitra' => $mitra->id_mitra,
            'nama'     => 'Roti Surplus',
            'tipe'     => Produk::TIPE_DIMAKAN,
            'stok'     => 5,
            'harga'    => 10000,
            'aktif'    => true,
        ], $overrideProduk));

        $kode = $overridePesanan['kode'] ?? ('LB-' . uniqid());
        $pesanan = Pesanan::create(array_merge([
            'kode'              => $kode,
            'user_id'           => $user->id,
            'produk_id'         => $produk->id,
            'id_mitra'          => $mitra->id_mitra,
            'penjual'           => $mitra->nama_usaha,
            'produk'            => $produk->nama,
            'qty'               => 2,
            'harga_satuan'      => 10000,
            'biaya_layanan'     => 2000,
            'total'             => 22000,
            'metode'            => 'QRIS',
            'status'            => 'menunggu',
            'status_bayar'      => 'lunas',
            'midtrans_order_id' => $kode . '-123456',
            'batas_respons'     => now('Asia/Jakarta')->addMinutes(15),
        ], $overridePesanan));

        return [$user, $mitra, $produk, $pesanan];
    }

    public function test_batal_saat_menunggu_konfirmasi_mengembalikan_stok_dan_memproses_refund(): void
    {
        [$user, $mitra, $produk, $pesanan] = $this->buatDataDasar();

        $gateway = Mockery::mock(MidtransGateway::class);
        $gateway->shouldReceive('refund')
            ->once()
            ->with($pesanan->midtrans_order_id, Mockery::on(function (array $params) use ($pesanan) {
                return ($params['refund_key'] ?? '') === ('refund-' . $pesanan->kode)
                    && ($params['amount'] ?? 0) === 22000;
            }))
            ->andReturn((object) ['status_code' => '200']);
        $this->app->instance(MidtransGateway::class, $gateway);

        Sanctum::actingAs($user);
        $res = $this->postJson("/api/pesanan/{$pesanan->kode}/batal");

        $res->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('refund_status', 'berhasil')
            ->assertJsonPath('data.status', 'dibatalkan')
            ->assertJsonPath('data.sumber_batal', 'pembeli')
            ->assertJsonPath('data.status_bayar', 'refund');

        $pesanan->refresh();
        $produk->refresh();
        $this->assertSame(7, (int) $produk->stok);
        $this->assertNotNull($pesanan->stok_dikembalikan_pada);
        $this->assertSame('berhasil', $pesanan->refund_status);
        $this->assertDatabaseMissing('pembayaran_refund_logs', [
            'pesanan_id' => $pesanan->id,
        ]);
    }

    public function test_batal_pada_semua_status_lain_ditolak_409_tanpa_mengubah_data(): void
    {
        $kasus = [
            [
                'override' => ['status' => 'diproses', 'status_bayar' => 'lunas'],
                'kode'     => 'ORDER_IN_PROCESS',
                'pesan'    => 'Pesanan tidak bisa dibatalkan karena sedang disiapkan mitra.',
            ],
            [
                'override' => ['status' => 'siap', 'status_bayar' => 'lunas'],
                'kode'     => 'ORDER_READY',
                'pesan'    => 'Pesanan tidak bisa dibatalkan karena sudah siap diambil.',
            ],
            [
                'override' => ['status' => 'selesai', 'status_bayar' => 'lunas'],
                'kode'     => 'ORDER_COMPLETED',
                'pesan'    => 'Pesanan tidak bisa dibatalkan karena sudah diambil.',
            ],
            [
                'override' => ['status' => 'dibatalkan', 'sumber_batal' => 'pembeli'],
                'kode'     => 'ORDER_ALREADY_CANCELLED',
                'pesan'    => 'Pesanan ini sudah dibatalkan sebelumnya.',
            ],
            [
                'override' => ['status' => 'ditolak', 'sumber_batal' => 'mitra'],
                'kode'     => 'ORDER_REJECTED',
                'pesan'    => 'Pesanan sudah ditolak mitra. Pengembalian dana diproses otomatis.',
            ],
            [
                'override' => ['status' => 'dibatalkan', 'alasan_batal' => 'Ditolak oleh mitra'],
                'kode'     => 'ORDER_REJECTED',
                'pesan'    => 'Pesanan sudah ditolak mitra. Pengembalian dana diproses otomatis.',
            ],
            [
                'override' => ['status' => 'tidak_diambil', 'status_bayar' => 'lunas'],
                'kode'     => 'ORDER_EXPIRED',
                'pesan'    => 'Pesanan sudah hangus karena melewati batas pengambilan. Dana tidak dikembalikan.',
            ],
            [
                'override' => ['status' => 'menunggu', 'status_bayar' => 'menunggu', 'total' => 22000],
                'kode'     => 'ORDER_PENDING_PAYMENT',
                'pesan'    => 'Pesanan belum dibayar. Selesaikan pembayaran atau tunggu hingga kedaluwarsa otomatis.',
            ],
        ];

        $gateway = Mockery::mock(MidtransGateway::class);
        $gateway->shouldNotReceive('refund');
        $this->app->instance(MidtransGateway::class, $gateway);

        foreach ($kasus as $i => $item) {
            [$user, , $produk, $pesanan] = $this->buatDataDasar(
                array_merge(['kode' => 'LB-TOLAK-' . $i], $item['override'])
            );
            $statusAwal = $pesanan->status;
            $stokAwal   = (int) $produk->stok;

            Sanctum::actingAs($user);
            $res = $this->postJson("/api/pesanan/{$pesanan->kode}/batal");

            $res->assertStatus(409)
                ->assertJsonPath('code', $item['kode'])
                ->assertJsonPath('message', $item['pesan']);

            $this->assertSame($statusAwal, $pesanan->fresh()->status);
            $this->assertSame($stokAwal, (int) $produk->fresh()->stok);
        }
    }

    public function test_pembeli_lain_tidak_bisa_membatalkan_pesanan_bukan_miliknya(): void
    {
        [, , $produk, $pesanan] = $this->buatDataDasar();
        $pembeliLain = User::create([
            'name'          => 'Orang Lain',
            'nama_pengguna' => 'orang_lain',
        ]);

        Sanctum::actingAs($pembeliLain);
        $res = $this->postJson("/api/pesanan/{$pesanan->kode}/batal");

        $res->assertStatus(404)
            ->assertJsonPath('code', 'ORDER_NOT_FOUND');

        $this->assertSame('menunggu', $pesanan->fresh()->status);
        $this->assertSame(5, (int) $produk->fresh()->stok);
    }

    public function test_tolak_mitra_wajib_alasan_saat_kosong_dan_menyimpan_alasan_plus_batal_otomatis_sistem(): void
    {
        [$user, $mitra, $produk, $pesananMitra] = $this->buatDataDasar(['kode' => 'LB-MITRA-1']);
        [, , , $pesananExpired] = $this->buatDataDasar([
            'kode'          => 'LB-AUTO-1',
            'user_id'       => $user->id,
            'id_mitra'      => $mitra->id_mitra,
            'produk_id'     => $produk->id,
            'qty'           => 1,
            'batas_respons' => now('Asia/Jakarta')->subMinutes(3),
        ]);

        $gateway = Mockery::mock(MidtransGateway::class);
        $gateway->shouldReceive('refund')->twice()->andReturn((object) ['status_code' => '200']);
        $this->app->instance(MidtransGateway::class, $gateway);

        // Kirim alasan kosong -> ditolak 422
        $resKosong = $this->postJson("/api/mitra/pesanan/{$pesananMitra->kode}/tolak", [
            'phone'  => $mitra->no_whatsapp,
            'alasan' => '   ',
        ]);
        $resKosong->assertStatus(422)->assertJsonPath('code', 'REJECT_REASON_REQUIRED');

        // Kirim alasan valid -> status='ditolak', status_enum='CANCELLED', stok kembali, refund diproses
        $resTolak = $this->postJson("/api/mitra/pesanan/{$pesananMitra->kode}/tolak", [
            'phone'  => $mitra->no_whatsapp,
            'alasan' => 'Stok roti hari ini habis',
        ]);
        $resTolak->assertOk()
            ->assertJsonPath('data.status', 'ditolak')
            ->assertJsonPath('data.status_enum', Pesanan::STATUS_CANCELLED)
            ->assertJsonPath('data.sumber_batal', 'mitra')
            ->assertJsonPath('data.alasan_batal', 'Stok roti hari ini habis');

        $notif = Notifikasi::where('penerima_id', $user->id)
            ->where('jenis', 'pesanan_ditolak')
            ->latest('id')
            ->first();
        $this->assertNotNull($notif);
        $this->assertStringContainsString('Stok roti hari ini habis', $notif->pesan);

        // Trigger sinkronisasi sistem langsung saat API /api/pesanan dipanggil (tanpa cron)
        Sanctum::actingAs($user);
        $this->getJson('/api/pesanan')->assertOk();

        $pesananExpired->refresh();
        $produk->refresh();
        $this->assertSame('dibatalkan', $pesananExpired->status);
        $this->assertSame('sistem', $pesananExpired->sumber_batal);
        $this->assertSame('Kedaluwarsa', $pesananExpired->toApi()['status_label']);
        // Stok awal 5 + 2 (ditolak) + 1 (batal otomatis) = 8
        $this->assertSame(8, (int) $produk->stok);
    }

    public function test_hangus_tidak_mengembalikan_stok_dan_tidak_ada_refund(): void
    {
        [, , $produk, $pesanan] = $this->buatDataDasar([
            'status'      => 'siap',
            'batas_ambil' => now('Asia/Jakarta')->subMinutes(10),
        ]);

        $gateway = Mockery::mock(MidtransGateway::class);
        $gateway->shouldNotReceive('refund');
        $this->app->instance(MidtransGateway::class, $gateway);

        $this->artisan('pesanan:cek-tidak-diambil')->assertExitCode(0);

        $pesanan->refresh();
        $produk->refresh();
        $this->assertSame('tidak_diambil', $pesanan->status);
        $this->assertSame('lunas', $pesanan->status_bayar);
        $this->assertNull($pesanan->stok_dikembalikan_pada);
        $this->assertSame(5, (int) $produk->stok);
    }

    public function test_revisi_1_metode_va_langsung_tandai_manual_tanpa_retry_dan_beri_tahu_pembeli(): void
    {
        [$user, , $produk, $pesanan] = $this->buatDataDasar([
            'metode' => 'BANK_TRANSFER',
        ]);

        $gateway = Mockery::mock(MidtransGateway::class);
        $gateway->shouldNotReceive('refund');
        $this->app->instance(MidtransGateway::class, $gateway);

        Sanctum::actingAs($user);
        $res = $this->postJson("/api/pesanan/{$pesanan->kode}/batal");

        $res->assertOk()
            ->assertJsonPath('refund_manual', true)
            ->assertJsonPath('refund_status', 'manual');
        $this->assertStringContainsString('manual', strtolower($res->json('message')));

        $pesanan->refresh();
        $this->assertSame('gagal_manual', $pesanan->refund_status);
        $this->assertDatabaseHas('pembayaran_refund_logs', [
            'pesanan_id'       => $pesanan->id,
            'status'           => PembayaranRefundLog::STATUS_MANUAL,
            'jumlah_percobaan' => 0,
        ]);

        // Job retry tidak memanggil ulang kasus manual
        $this->assertSame(0, PembayaranRefundService::cobaUlangSemuaRefund());
        $this->assertSame(7, (int) $produk->fresh()->stok);
    }

    public function test_revisi_2_retry_backoff_max_5_recovery_menunggu_timeout_status_dan_idempotensi_ganda(): void
    {
        [$user, , $produk, $pesanan] = $this->buatDataDasar();

        $gateway = Mockery::mock(MidtransGateway::class);
        $gateway->shouldReceive('status')->andThrow(new \RuntimeException('timeout'));
        $gateway->shouldReceive('refund')->times(5)->andThrow(new \RuntimeException('Midtrans 500'));
        $this->app->instance(MidtransGateway::class, $gateway);

        Sanctum::actingAs($user);
        $res = $this->postJson("/api/pesanan/{$pesanan->kode}/batal");
        $res->assertOk()->assertJsonPath('refund_status', 'pending_retry');

        // Permintaan ganda saat sudah batal ditolak 409 dan stok hanya kembali satu kali
        $this->postJson("/api/pesanan/{$pesanan->kode}/batal")
            ->assertStatus(409)
            ->assertJsonPath('code', 'ORDER_ALREADY_CANCELLED');
        $this->assertSame(7, (int) $produk->fresh()->stok);

        // Percobaan ke 2, 3, 4, 5 dengan backoff eksponensial
        for ($percobaan = 2; $percobaan <= 5; $percobaan++) {
            $log = PembayaranRefundLog::where('pesanan_id', $pesanan->id)->first();
            $this->assertSame(PembayaranRefundLog::STATUS_PENDING_RETRY, $log->status);
            $log->percobaan_berikutnya_at = now('Asia/Jakarta')->subSecond();
            $log->save();

            PembayaranRefundService::cobaUlangSemuaRefund();
        }

        $logAkhir = PembayaranRefundLog::where('pesanan_id', $pesanan->id)->first();
        $this->assertSame(5, (int) $logAkhir->jumlah_percobaan);
        $this->assertSame(PembayaranRefundLog::STATUS_MANUAL, $logAkhir->status);
        $this->assertSame('gagal_manual', $pesanan->fresh()->refund_status);

        // Uji timeout recovery via Midtrans::status -> tidak panggil refund() lagi jika sudah refund di Midtrans
        [, , , $pesananTimeout] = $this->buatDataDasar([
            'kode'    => 'LB-TIMEOUT-STATUS',
            'user_id' => $user->id,
        ]);
        $gw2 = Mockery::mock(MidtransGateway::class);
        $gw2->shouldReceive('refund')->once()->andThrow(new \RuntimeException('cURL timeout'));
        $gw2->shouldReceive('status')->once()->andReturn((object) ['transaction_status' => 'refund']);
        $this->app->instance(MidtransGateway::class, $gw2);

        $hasilTimeout = PembatalanPesananService::batalkanOlehPembeli($user->id, $pesananTimeout->kode);
        $this->assertTrue($hasilTimeout['ok']);
        $this->assertSame('berhasil', $hasilTimeout['refund']['status']);
        $this->assertSame('berhasil', $pesananTimeout->fresh()->refund_status);

        // Uji recovery pesanan crash yang masih berstatus refund_status='menunggu' tanpa log
        [, , , $pesananStuck] = $this->buatDataDasar([
            'kode'          => 'LB-STUCK-MENUNGGU',
            'status'        => 'dibatalkan',
            'refund_status' => 'menunggu',
            'refund_key'    => 'refund-LB-STUCK-MENUNGGU',
        ]);
        $gw3 = Mockery::mock(MidtransGateway::class);
        $gw3->shouldReceive('refund')->once()->andReturn((object) ['status_code' => '200']);
        $this->app->instance(MidtransGateway::class, $gw3);

        $recovered = PembayaranRefundService::cobaUlangSemuaRefund();
        $this->assertSame(1, $recovered);
        $this->assertSame('berhasil', $pesananStuck->fresh()->refund_status);

        // Uji lock guard mencegah worker ganda memproses pesanan yang sama
        [, , , $pesananLocked] = $this->buatDataDasar(['kode' => 'LB-LOCKED']);
        $lock = Cache::lock("refund:pesanan:{$pesananLocked->id}", 60);
        $this->assertTrue($lock->get());
        $terkunci = PembayaranRefundService::prosesRefundPesanan($pesananLocked, 'Uji lock');
        $this->assertSame('terkunci', $terkunci['status']);
        $lock->release();
    }

    public function test_revisi_3_stok_kembali_walau_produk_nonaktif_dan_expired_tetap_tidak_bisa_dibeli(): void
    {
        [$user, , $produk, $pesanan] = $this->buatDataDasar([], [
            'aktif'      => false,
            'stok'       => 1,
            'kadaluarsa' => now('Asia/Jakarta')->subHour(),
        ]);

        $gateway = Mockery::mock(MidtransGateway::class);
        $gateway->shouldReceive('refund')->once()->andReturn((object) ['status_code' => '200']);
        $this->app->instance(MidtransGateway::class, $gateway);

        Sanctum::actingAs($user);
        $this->postJson("/api/pesanan/{$pesanan->kode}/batal")->assertOk();
        $this->assertSame(3, (int) $produk->fresh()->stok);

        // Pastikan produk nonaktif / kedaluwarsa tetap tidak bisa dibeli ulang
        $this->postJson('/api/pesanan', [
            'produk_id' => $produk->id,
            'qty'       => 1,
        ])->assertStatus(422);
    }

    public function test_revisi_4_pembayaran_kedaluwarsa_scheduler_dan_webhook_kembalikan_stok_tepat_satu_kali(): void
    {
        [, , $produk, $pesanan] = $this->buatDataDasar([
            'status'              => 'menunggu',
            'status_bayar'        => 'menunggu',
            'bayar_kedaluwarsa_at' => now('Asia/Jakarta')->subMinutes(5),
        ]);

        $this->artisan('pesanan:cek-bayar-expired')->assertExitCode(0);
        $this->assertSame(7, (int) $produk->fresh()->stok);
        $this->assertSame('kedaluwarsa', $pesanan->fresh()->status_bayar);

        // Webhook expire datang belakangan -> stok tidak boleh bertambah lagi
        $orderId = $pesanan->midtrans_order_id;
        $sig = hash('sha512', $orderId . '407' . '22000.00' . 'test-server-key');
        $this->postJson('/api/midtrans/webhook', [
            'order_id'           => $orderId,
            'status_code'        => '407',
            'gross_amount'       => '22000.00',
            'signature_key'      => $sig,
            'transaction_status' => 'expire',
            'payment_type'       => 'qris',
        ])->assertOk();

        $this->assertSame(7, (int) $produk->fresh()->stok);
    }

    public function test_revisi_5_settlement_terlambat_setelah_batal_tetap_batal_dan_masuk_alur_refund(): void
    {
        [, , $produk, $pesanan] = $this->buatDataDasar([
            'status'                => 'dibatalkan',
            'sumber_batal'          => 'sistem',
            'status_bayar'          => 'kedaluwarsa',
            'stok_dikembalikan_pada' => now('Asia/Jakarta')->subMinutes(2),
        ]);

        $gateway = Mockery::mock(MidtransGateway::class);
        $gateway->shouldReceive('refund')->once()->andReturn((object) ['status_code' => '200']);
        $this->app->instance(MidtransGateway::class, $gateway);

        $orderId = $pesanan->midtrans_order_id;
        $sig = hash('sha512', $orderId . '200' . '22000.00' . 'test-server-key');
        $this->postJson('/api/midtrans/webhook', [
            'order_id'           => $orderId,
            'status_code'        => '200',
            'gross_amount'       => '22000.00',
            'signature_key'      => $sig,
            'transaction_status' => 'settlement',
            'fraud_status'       => 'accept',
            'payment_type'       => 'qris',
        ])->assertOk();

        $pesanan->refresh();
        $this->assertSame('dibatalkan', $pesanan->status);
        $this->assertSame('refund', $pesanan->status_bayar);
        $this->assertSame('berhasil', $pesanan->refund_status);
        $this->assertSame(5, (int) $produk->fresh()->stok);
    }
}
