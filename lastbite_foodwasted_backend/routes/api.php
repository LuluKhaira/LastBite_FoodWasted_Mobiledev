<?php

use App\Http\Controllers\Api\AkunController;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\BantuanPesanController;
use App\Http\Controllers\Api\FaqController;
use App\Http\Controllers\Api\KategoriController;
use App\Http\Controllers\Api\LokasiPembeliController;
use App\Http\Controllers\Api\MitraFavoritController;
use App\Http\Controllers\Api\MitraRegisterController;
use App\Http\Controllers\Api\NotifikasiController;
use App\Http\Controllers\Api\PesananController;
use App\Http\Controllers\Api\PetaController;
use App\Http\Controllers\Api\ProdukController;
use App\Http\Controllers\Api\ProfilController;
use App\Http\Controllers\Api\TokoController;
use App\Http\Controllers\Api\UlasanController;
use Illuminate\Support\Facades\Route;
use App\Http\Controllers\Api\MitraStatusController;
use App\Http\Controllers\Api\dashboard_mitra\MitraDashboardController;
use App\Http\Controllers\Auth\EmailOtpController;
use App\Http\Controllers\Api\GoogleAuthController;
use App\Http\Controllers\Api\PembayaranController;
use App\Http\Controllers\Api\dashboard_mitra\MitraPesananController;
use App\Http\Controllers\Api\dashboard_mitra\ProdukMitraController;
use App\Http\Controllers\Api\dashboard_mitra\JamOperasionalController;

// MITRA
// ============================================================
Route::post('/mitra/set-password', [MitraRegisterController::class, 'setPassword']);
Route::post('/mitra/register-phone', [MitraRegisterController::class, 'registerPhone']);
Route::post('/mitra/verify-otp', [MitraRegisterController::class, 'verifyOtp']);
Route::post('/mitra/set-business', [MitraRegisterController::class, 'setBusinessCategory']);
Route::post('/mitra/set-address', [MitraRegisterController::class, 'setAddress']);
Route::post('/mitra/set-documents', [MitraRegisterController::class, 'setDocuments']);
// MitraStatusController belum di-import & belum ada di daftar controller-mu;
// baris ini tetap ada seperti semula, tapi akan error bila dipanggil.
Route::post('/mitra/check-status', [\App\Http\Controllers\Api\MitraStatusController::class, 'check']);
//mitra produk
Route::post('/mitra/produk/list', [ProdukMitraController::class, 'index']);
Route::post('/mitra/produk/stok', [ProdukMitraController::class, 'updateStok']);
Route::post('/mitra/produk/aktif', [ProdukMitraController::class, 'updateAktif']);
Route::post('/mitra/produk/update', [ProdukController::class, 'update']);
Route::get('/produk/opsi-pengalihan', [ProdukController::class, 'opsiPengalihan']);
Route::post('/mitra/produk/alihkan', [ProdukController::class, 'alihkanManual']);
Route::post('/mitra/produk/konfirmasi-pengalihan', [ProdukMitraController::class, 'konfirmasiPengalihan']);
Route::post('/mitra/produk/menunggu-konfirmasi', [ProdukMitraController::class, 'menungguKonfirmasi']);

// ============================================================
// AKSES FOTO / GAMBAR PRODUK
// ============================================================
Route::get('/foto/{path}', [ProdukController::class, 'tampilFoto'])->where('path', '.*');
Route::get('/produk/foto/{path}', [ProdukController::class, 'tampilFoto'])->where('path', '.*');
Route::get('/storage/{path}', [ProdukController::class, 'tampilFoto'])->where('path', '.*');

// ============================================================
// PELANGGAN (publik)
// ============================================================
Route::post('/register', [AuthController::class, 'register']);
Route::post('/login', [AuthController::class, 'login']);
Route::post('/login-mitra', [AuthController::class, 'loginMitra']);
//MITRA DASHBOARD
Route::post('/mitra/dashboard', [MitraDashboardController::class, 'show']);
Route::post('/mitra/toko-status', [MitraDashboardController::class, 'setStatusToko']);
Route::post('/mitra/lokasi', [MitraDashboardController::class, 'updateLokasi']);
Route::post('/mitra/profil/simpan', [MitraDashboardController::class, 'updateProfil']);
Route::post('/mitra/keamanan/status', [MitraDashboardController::class, 'statusKeamanan']);
Route::post('/mitra/keamanan/simpan', [MitraDashboardController::class, 'simpanKeamanan']);
Route::post('/mitra/transaksi', [MitraDashboardController::class, 'riwayatTransaksi']);
Route::post('/mitra/produk', [\App\Http\Controllers\Api\dashboard_mitra\MitraProdukController::class, 'store']);
Route::post('/mitra/produk/template', [\App\Http\Controllers\Api\dashboard_mitra\MitraProdukController::class, 'template']);
Route::post('/mitra/jam-buka', [JamOperasionalController::class, 'show']);
Route::post('/mitra/jam-buka/simpan', [JamOperasionalController::class, 'simpan']);
Route::post('/mitra/notifikasi', [NotifikasiController::class, 'mitra']);
Route::post('/mitra/notifikasi/pengaturan', [NotifikasiController::class, 'pengaturanMitra']);
Route::post('/mitra/notifikasi/pengaturan/simpan', [NotifikasiController::class, 'simpanPengaturanMitra']);
Route::post('/mitra/notifikasi/unread-count', [NotifikasiController::class, 'unreadMitra']);
Route::post('/mitra/notifikasi/baca', [NotifikasiController::class, 'bacaMitra']);
Route::post('/mitra/notifikasi/baca-semua', [NotifikasiController::class, 'bacaMitra']);
Route::post('/mitra/notifikasi/{id}/baca', [NotifikasiController::class, 'bacaSatuMitra'])->whereNumber('id');
Route::post('/mitra/notifikasi/{id}/hapus', [NotifikasiController::class, 'hapusMitra'])->whereNumber('id');
Route::delete('/mitra/notifikasi/{id}', [NotifikasiController::class, 'hapusMitra'])->whereNumber('id');

// daftar & masuk via WhatsApp OTP & Email OTP
Route::prefix('auth')->group(function () {
    Route::post('/register-phone', [AuthController::class, 'registerPhone'])->middleware('throttle:10,1');
    Route::post('/login-phone',    [AuthController::class, 'loginPhone'])->middleware('throttle:10,1');
    Route::post('/verify-otp',     [AuthController::class, 'verifyOtp'])->middleware('throttle:15,1');
    Route::post('/resend-otp',     [AuthController::class, 'resendOtp'])->middleware('throttle:6,1');

    // Email OTP publik (masuk & verifikasi tanpa login)
    Route::post('/login-email',      [EmailOtpController::class, 'kirim'])->middleware('throttle:10,1');
    Route::post('/verify-email-otp', [EmailOtpController::class, 'verifikasi'])->middleware('throttle:15,1');

    // Lupa kata sandi (email & WhatsApp OTP)
    Route::post('/lupa-sandi/kirim', [AuthController::class, 'kirimOtpResetSandi'])->middleware('throttle:10,1');
    Route::post('/lupa-sandi/reset', [AuthController::class, 'resetSandi'])->middleware('throttle:15,1');
});

// Alias tanpa prefix /auth untuk fleksibilitas client
Route::post('/login-email',      [EmailOtpController::class, 'kirim'])->middleware('throttle:10,1');
Route::post('/verify-email-otp', [EmailOtpController::class, 'verifikasi'])->middleware('throttle:15,1');

// Webhook Midtrans (publik, dipanggil server Midtrans)
Route::post('/midtrans/webhook', [PembayaranController::class, 'webhook']);
Route::post('/payment/webhook',  [PembayaranController::class, 'webhook']);

// Partner / Mitra order API (publik atau berbasis token mitra)
Route::post('/partner/orders',                     [MitraPesananController::class, 'index']);
Route::get('/partner/orders',                      [MitraPesananController::class, 'index']);
Route::post('/partner/orders/verify-pickup',       [MitraPesananController::class, 'ambil']);
Route::post('/partner/orders/{order_id}/ready',    [MitraPesananController::class, 'siap']);
Route::post('/mitra/pesanan',                      [MitraPesananController::class, 'index']);
Route::post('/mitra/pesanan/verify-pickup',        [MitraPesananController::class, 'ambil']);
Route::post('/mitra/pesanan/{kode}',               [MitraPesananController::class, 'show']);
Route::get('/mitra/pesanan/{kode}',                [MitraPesananController::class, 'show']);
Route::post('/mitra/pesanan/{kode}/terima',        [MitraPesananController::class, 'terima']);
Route::post('/mitra/pesanan/{kode}/siap',          [MitraPesananController::class, 'siap']);
Route::post('/mitra/pesanan/{kode}/ambil',         [MitraPesananController::class, 'ambil']);
Route::post('/mitra/pesanan/{kode}/tolak',         [MitraPesananController::class, 'tolak']);
Route::post('/mitra/pesanan/{kode}/lokasi-pembeli',[LokasiPembeliController::class, 'lokasiMitra']);
Route::get('/mitra/pesanan/{kode}/lokasi-pembeli', [LokasiPembeliController::class, 'lokasiMitra']);

// Jika URL mengarah langsung ke nama file gambar produk (misal: /api/produk/xxx.png)
Route::get('/produk/{file}', [ProdukController::class, 'tampilFoto'])
    ->where('file', '.*\.(jpg|jpeg|png|gif|webp|svg|bmp)');

Route::get('/produk', [ProdukController::class, 'index']);
Route::get('/produk/{produk}', [ProdukController::class, 'show'])->whereNumber('produk');
Route::get('/peta/toko', [PetaController::class, 'tokoTerdekat']);

Route::get('/faq', [FaqController::class, 'index']);
Route::get('/kategori', [KategoriController::class, 'index']);
Route::get('/toko/{idMitra}', [TokoController::class, 'show'])->whereNumber('idMitra');
Route::get('/toko/{idMitra}/sertifikat-halal', [TokoController::class, 'sertifikatHalal'])->whereNumber('idMitra');
Route::get('/toko/{idMitra}/ulasan', [UlasanController::class, 'ulasanToko'])->whereNumber('idMitra');

// ============================================================
// PELANGGAN (harus login)
// ============================================================
Route::middleware('auth:sanctum')->group(function () {
    Route::get('/me', [AuthController::class, 'me']);
    Route::post('/logout', [AuthController::class, 'logout']);

    // pesanan
    Route::get('/pesanan', [PesananController::class, 'index']);
    Route::post('/pesanan', [PesananController::class, 'store']);
    Route::get('/pesanan/{kode}', [PesananController::class, 'show']);
    Route::post('/pesanan/{kode}/batal', [PesananController::class, 'batal']);
    Route::post('/orders/{order_id}/cancel', [PesananController::class, 'batal']);
    Route::post('/pesanan/{kode}/lokasi', [LokasiPembeliController::class, 'perbaruiPelanggan'])->middleware('throttle:20,1');
    Route::delete('/pesanan/{kode}/lokasi', [LokasiPembeliController::class, 'hentikanPelanggan']);
    Route::post('/pesanan/{kode}/rating', [PesananController::class, 'rating']);

    // ulasan pelanggan
    Route::post('/ulasan', [UlasanController::class, 'store']);
    Route::get('/ulasan/menunggu', [UlasanController::class, 'menunggu']);
    Route::get('/ulasan/saya', [UlasanController::class, 'saya']);

    // profil & akun
    Route::get('/profil', [ProfilController::class, 'show']);
    Route::put('/profil', [ProfilController::class, 'update']);
    Route::post('/profil', [ProfilController::class, 'update']);
    Route::get('/notifikasi', [NotifikasiController::class, 'pelanggan']);
    Route::get('/notifikasi/unread-count', [NotifikasiController::class, 'unreadPelanggan']);
    Route::post('/notifikasi/baca', [NotifikasiController::class, 'bacaPelanggan']);
    Route::post('/notifikasi/baca-semua', [NotifikasiController::class, 'bacaPelanggan']);
    Route::post('/notifikasi/{id}/baca', [NotifikasiController::class, 'bacaSatuPelanggan'])->whereNumber('id');
    Route::delete('/notifikasi/{id}', [NotifikasiController::class, 'hapusPelanggan'])->whereNumber('id');
    Route::put('/akun/password', [AkunController::class, 'ubahPassword']);
    Route::post('/akun/logout-lainnya', [AkunController::class, 'logoutLainnya']);

    // mitra favorit
    Route::get('/mitra-favorit', [MitraFavoritController::class, 'index']);
    Route::get('/mitra-favorit/status', [MitraFavoritController::class, 'status']);
    Route::post('/mitra-favorit/toggle', [MitraFavoritController::class, 'toggle']);
    Route::delete('/mitra-favorit/{idMitra}', [MitraFavoritController::class, 'destroy']);

    // live chat CS
    Route::get('/bantuan/pesan', [BantuanPesanController::class, 'index']);
    Route::post('/bantuan/pesan', [BantuanPesanController::class, 'store']);

    // verifikasi email akun pengguna yang sedang login
    Route::post('/akun/email/kirim-otp',  [EmailOtpController::class, 'kirimVerifikasi'])->middleware('throttle:6,1');
    Route::post('/akun/email/verifikasi', [EmailOtpController::class, 'verifikasiEmail'])->middleware('throttle:15,1');

    // login via Google
    Route::post('/auth/google', [GoogleAuthController::class, 'login']);

    //otp gmail
    
    Route::post('/email-otp/kirim', [EmailOtpController::class, 'kirim']);
    Route::post('/email-otp/verifikasi', [EmailOtpController::class, 'verifikasi']);

    
    // pembayaran via Midtrans
    Route::post('/pesanan/{kode}/bayar', [PembayaranController::class, 'buat']);
    Route::get('/pesanan/{kode}/cek-bayar', [PembayaranController::class, 'cek']);

    Route::middleware('auth:sanctum')->group(function () {
    Route::post('/akun/email/kirim-otp',  [EmailOtpController::class, 'kirimVerifikasi']);
    Route::post('/akun/email/verifikasi', [EmailOtpController::class, 'verifikasiEmail']);
    });
// ============================================================
});