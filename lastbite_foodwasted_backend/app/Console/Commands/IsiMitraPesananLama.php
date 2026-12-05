<?php

namespace App\Console\Commands;

use App\Models\Mitra;
use App\Models\Pesanan;
use App\Models\Produk;
use Illuminate\Console\Command;

class IsiMitraPesananLama extends Command
{
    protected $signature = 'pesanan:isi-mitra-lama {--dry-run : Tampilkan simulasi tanpa menyimpan perubahan}';

    protected $description = 'Mengisi id_mitra yang kosong pada pesanan lama dari data produk atau nama toko mitra secara aman';

    public function handle(): int
    {
        $dryRun = (bool) $this->option('dry-run');
        $daftar = Pesanan::whereNull('id_mitra')->orderBy('id')->get();

        if ($daftar->isEmpty()) {
            $this->info('Tidak ada pesanan dengan id_mitra kosong.');
            return self::SUCCESS;
        }

        $terisiDariProduk = 0;
        $terisiDariNama = 0;
        $tidakDitemukan = 0;

        foreach ($daftar as $p) {
            $idMitra = null;
            $sumber = null;

            // 1. Telusuri lewat produk_id -> produks.id_mitra
            if ($p->produk_id) {
                $kandidat = Produk::where('id', $p->produk_id)->value('id_mitra');
                if ($kandidat && Mitra::where('id_mitra', $kandidat)->exists()) {
                    $idMitra = (int) $kandidat;
                    $sumber = 'produk';
                }
            }

            // 2. Cadangan: telusuri lewat nama penjual -> mitras.nama_usaha
            if (! $idMitra && ! empty(trim((string) $p->penjual))) {
                $nama = mb_strtolower(trim((string) $p->penjual));
                $kandidat = Mitra::whereRaw('LOWER(TRIM(nama_usaha)) = ?', [$nama])->value('id_mitra');
                if ($kandidat) {
                    $idMitra = (int) $kandidat;
                    $sumber = 'nama_toko';
                }
            }

            if ($idMitra) {
                if (! $dryRun) {
                    $p->update(['id_mitra' => $idMitra]);
                }
                if ($sumber === 'produk') {
                    $terisiDariProduk++;
                } else {
                    $terisiDariNama++;
                }
                $this->line("[OK] #{$p->kode} -> id_mitra={$idMitra} (dari {$sumber})");
            } else {
                $tidakDitemukan++;
                $this->warn("[LEWATI] #{$p->kode} -> produk/mitra asal sudah tidak ada di database.");
            }
        }

        $mode = $dryRun ? 'SIMULASI (dry-run)' : 'SELESAI';
        $this->info("{$mode}: total={$daftar->count()}, dari_produk={$terisiDariProduk}, dari_nama_toko={$terisiDariNama}, dilewati={$tidakDitemukan}");

        return self::SUCCESS;
    }
}
