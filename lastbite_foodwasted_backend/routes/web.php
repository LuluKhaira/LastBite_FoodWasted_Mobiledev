<?php

use App\Http\Controllers\Admin\AuthController;
use App\Http\Controllers\Admin\DashboardController;
use App\Http\Controllers\Admin\DokumenController;
use App\Http\Controllers\Admin\MitraVerifikasiController;
use App\Http\Controllers\Admin\ManajemenController;
use App\Http\Controllers\Admin\AturanHargaController;
use App\Http\Controllers\Admin\KategoriController;
use App\Http\Controllers\Admin\LaporanController;
use App\Http\Controllers\Api\ProdukController;
use App\Http\Middleware\AdminAuth;
use Illuminate\Support\Facades\Route;

// Login admin
Route::get('/', [AuthController::class, 'showLogin'])->name('admin.login');
Route::post('/login', [AuthController::class, 'adminLogin'])
    ->middleware('throttle:5,1')
    ->name('admin.login.submit');

// Halaman admin (wajib login)
Route::middleware(AdminAuth::class)->group(function () {
    // Dashboard
    Route::get('/admin', [DashboardController::class, 'index'])->name('admin.dashboard');

    // Aksi Verifikasi (dari dashboard)
    Route::post('/admin/mitra/{id}/setujui', [MitraVerifikasiController::class, 'setujui'])->name('admin.mitra.setujui');
    Route::post('/admin/mitra/{id}/tolak', [MitraVerifikasiController::class, 'tolak'])->name('admin.mitra.tolak');

    // Dokumen
    Route::get('/admin/mitra/{id}/dokumen/{field}', [DokumenController::class, 'show'])
        ->whereIn('field', ['foto_ktp', 'foto_npwp', 'sertifikat_halal'])
        ->name('admin.mitra.dokumen');

    // Menu sidebar
    Route::get('/admin/verifikasi', [ManajemenController::class, 'verifikasi'])->name('admin.verifikasi');
    Route::get('/admin/mitra', [ManajemenController::class, 'mitra'])->name('admin.mitra');
    Route::get('/admin/pengguna', [ManajemenController::class, 'pengguna'])->name('admin.pengguna');
    Route::get('/admin/produk', [ManajemenController::class, 'produk'])->name('admin.produk');
    Route::patch('/admin/produk/{produk}/toggle', [ManajemenController::class, 'toggleProduk'])->name('admin.produk.toggle');
    Route::post('/admin/produk/{produk}/peringatan', [ManajemenController::class, 'peringatanProduk'])->name('admin.produk.peringatan');
    Route::get('/admin/pesanan', [ManajemenController::class, 'pesanan'])->name('admin.pesanan');
    Route::get('/admin/laporan', fn () => redirect()->route('admin.dashboard', request()->query()))->name('admin.laporan');
    Route::get('/admin/laporan/ekspor-excel', [LaporanController::class, 'eksporExcel'])->name('admin.laporan.eksporExcel');
    Route::get('/admin/laporan/ekspor-pdf', [LaporanController::class, 'eksporPdf'])->name('admin.laporan.eksporPdf');

    // Aturan harga (dinonaktifkan - dialihkan ke dashboard)
    Route::get('/admin/aturan-harga', fn () => redirect()->route('admin.dashboard'))->name('admin.aturan');

    // Kategori produk
    Route::get('/admin/kategori', [KategoriController::class, 'index'])->name('admin.kategori');
    Route::post('/admin/kategori', [KategoriController::class, 'store'])->name('admin.kategori.simpan');
    Route::put('/admin/kategori/{id}', [KategoriController::class, 'update'])->name('admin.kategori.update');
    Route::delete('/admin/kategori/{id}', [KategoriController::class, 'destroy'])->name('admin.kategori.hapus');
    Route::post('/admin/kategori/{id}/toggle', [KategoriController::class, 'toggle'])->name('admin.kategori.toggle');
    Route::post('/admin/kategori/{id}/toggle-sensitif', [KategoriController::class, 'toggleSensitif'])->name('admin.kategori.toggleSensitif');

    // Logout
    Route::post('/logout', [AuthController::class, 'adminLogout'])->name('admin.logout');
});

// Akses publik foto/gambar
Route::get('/storage/{path}', [ProdukController::class, 'tampilFoto'])->where('path', '.*');
Route::get('/foto/{path}', [ProdukController::class, 'tampilFoto'])->where('path', '.*');
Route::get('/produk/{file}', [ProdukController::class, 'tampilFoto'])
    ->where('file', '.*\.(jpg|jpeg|png|gif|webp|svg|bmp)');