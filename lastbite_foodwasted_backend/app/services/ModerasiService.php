<?php

namespace App\Services;

use App\Models\LokasiPembeli;
use App\Models\Mitra;
use App\Models\Notifikasi;
use App\Models\Pesanan;
use App\Models\Produk;
use App\Models\User;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

class ModerasiService
{
    public static function batasPeringatan(): int
    {
        return max(1, (int) config('moderasi.batas_peringatan', 3));
    }

    public static function durasiBlokirPelangganHari(): int
    {
        return max(1, (int) config('moderasi.durasi_blokir_pelanggan_hari', 2));
    }

    public static function durasiNonaktifMitraHari(): int
    {
        return max(1, (int) config('moderasi.durasi_nonaktif_mitra_hari', 3));
    }

    public static function formatTanggalJam(Carbon $waktu): string
    {
        return $waktu->copy()
            ->timezone('Asia/Jakarta')
            ->locale('id')
            ->translatedFormat('d M Y, H.i') . ' WIB';
    }

    /**
     * Jika masa blokir pelanggan sudah lewat, buka blokir otomatis & reset pelanggaran ke 0.
     */
    public static function sinkronkanStatusPelanggan(User $user): User
    {
        if (! Schema::hasColumn('users', 'diblokir_sampai')) {
            return $user;
        }

        if ($user->diblokir_sampai !== null && Carbon::parse($user->diblokir_sampai)->lessThanOrEqualTo(now())) {
            $user->forceFill([
                'diblokir_sampai'   => null,
                'jumlah_peringatan' => 0,
            ])->save();
        }

        return $user;
    }

    public static function apakahPelangganDiblokir(User $user): bool
    {
        self::sinkronkanStatusPelanggan($user);

        return $user->diblokir_sampai !== null
            && Carbon::parse($user->diblokir_sampai)->greaterThan(now());
    }

    public static function pesanBlokirPelanggan(User $user): ?string
    {
        if (! self::apakahPelangganDiblokir($user)) {
            return null;
        }

        $sampai = self::formatTanggalJam(Carbon::parse($user->diblokir_sampai));

        return "Akunmu diistirahatkan sampai {$sampai} karena beberapa kali tidak mengambil pesanan.";
    }

    /**
     * Jika masa nonaktif mitra sudah selesai, aktifkan kembali otomatis & reset pelanggaran ke 0.
     */
    public static function sinkronkanStatusMitra(Mitra $mitra): Mitra
    {
        if (! Schema::hasColumn('mitras', 'dinonaktifkan_sampai')) {
            return $mitra;
        }

        if ($mitra->dinonaktifkan_sampai !== null && Carbon::parse($mitra->dinonaktifkan_sampai)->lessThanOrEqualTo(now())) {
            $mitra->forceFill([
                'dinonaktifkan_sampai' => null,
                'jumlah_peringatan'    => 0,
            ])->save();
        }

        return $mitra;
    }

    public static function apakahMitraNonaktif(Mitra $mitra): bool
    {
        self::sinkronkanStatusMitra($mitra);

        return $mitra->dinonaktifkan_sampai !== null
            && Carbon::parse($mitra->dinonaktifkan_sampai)->greaterThan(now());
    }

    public static function pesanNonaktifMitra(Mitra $mitra): ?string
    {
        if (! self::apakahMitraNonaktif($mitra)) {
            return null;
        }

        $sampai = self::formatTanggalJam(Carbon::parse($mitra->dinonaktifkan_sampai));

        return "Akunmu dinonaktifkan sampai {$sampai} karena beberapa kali melanggar ketentuan.";
    }

    /**
     * Dipanggil saat request pelanggan/mitra agar tidak bergantung penuh pada cron di lokal.
     */
    public static function prosesPesananKedaluwarsaDenganJeda(?int $mitraId = null, ?int $userId = null): int
    {
        if (! Schema::hasTable('pesanans') || ! Schema::hasTable('notifikasis')) {
            return 0;
        }

        $jumlah = PembatalanPesananService::sinkronkanKedaluwarsaSekarang($mitraId, $userId);
        $jumlah += self::prosesPesananTidakDiambilKedaluwarsa();

        return $jumlah;
    }

    /**
     * Tandai semua pesanan berstatus 'siap' yang melewati batas_ambil sebagai 'tidak_diambil'.
     */
    public static function prosesPesananTidakDiambilKedaluwarsa(): int
    {
        $kandidat = Pesanan::with('user')
            ->where('status', 'siap')
            ->whereNotNull('batas_ambil')
            ->where('batas_ambil', '<', now())
            ->get();

        $jumlah = 0;

        foreach ($kandidat as $pesanan) {
            DB::transaction(function () use ($pesanan, &$jumlah) {
                $p = Pesanan::where('id', $pesanan->id)->lockForUpdate()->first();
                if (! $p || $p->status !== 'siap' || ! $p->batas_ambil || $p->batas_ambil->greaterThanOrEqualTo(now())) {
                    return;
                }

                $p->update(['status' => 'tidak_diambil']);
                LokasiPembeli::where('pesanan_id', $p->id)->delete();
                $jumlah++;

                $user = User::where('id', $p->user_id)->lockForUpdate()->first();
                if (! $user) {
                    return;
                }

                self::sinkronkanStatusPelanggan($user);
                $batas = self::batasPeringatan();
                $hitungan = (int) $user->jumlah_peringatan + 1;

                Notifikasi::create([
                    'penerima_tipe'        => 'pelanggan',
                    'penerima_id'          => $user->id,
                    'judul'                => 'Pesanan Tidak Diambil',
                    'pesan'                => "Pesanan #{$p->kode} melewati batas jam pengambilan dan tercatat tidak diambil. Peringatan kamu saat ini {$hitungan} dari {$batas}.",
                    'jenis'                => 'pesanan_tidak_diambil',
                    'is_peringatan'        => true,
                    'menambah_pelanggaran' => true,
                    'referensi_tipe'       => 'pesanan',
                    'referensi_id'         => $p->id,
                ]);

                $updateUser = ['jumlah_peringatan' => $hitungan];

                if ($hitungan > $batas) {
                    $sampai = now('Asia/Jakarta')->addDays(self::durasiBlokirPelangganHari());
                    $updateUser['diblokir_sampai'] = $sampai;

                    Notifikasi::create([
                        'penerima_tipe'        => 'pelanggan',
                        'penerima_id'          => $user->id,
                        'judul'                => 'Akun Diistirahatkan Sementara',
                        'pesan'                => 'Akunmu diistirahatkan sampai ' . self::formatTanggalJam($sampai) . ' karena beberapa kali tidak mengambil pesanan.',
                        'jenis'                => 'blokir_akun',
                        'is_peringatan'        => true,
                        'menambah_pelanggaran' => false,
                        'referensi_tipe'       => 'user',
                        'referensi_id'         => $user->id,
                    ]);
                }

                $user->forceFill($updateUser)->save();
            });
        }

        return $jumlah;
    }

    /**
     * Beri peringatan pada produk bermasalah dari panel admin.
     * - 'gambar_kurang_bagus': hanya kirim notifikasi, tidak menambah pelanggaran mitra.
     * - 'gambar_tidak_pantas': kirim peringatan keras & tambah pelanggaran mitra (+1).
     */
    public static function beriPeringatanProduk(Produk $produk, string $alasan): array
    {
        return DB::transaction(function () use ($produk, $alasan) {
            $mitra = Mitra::where('id_mitra', $produk->id_mitra)->lockForUpdate()->first();
            if (! $mitra) {
                return ['ok' => false, 'pesan' => 'Mitra pemilik produk tidak ditemukan.'];
            }

            if ($alasan === 'gambar_kurang_bagus') {
                Notifikasi::create([
                    'penerima_tipe'        => 'mitra',
                    'penerima_id'          => $mitra->id_mitra,
                    'judul'                => 'Perlu Perbaikan Foto Produk',
                    'pesan'                => "Foto produk {$produk->nama} kurang bagus, tolong ganti dengan foto yang lebih jelas.",
                    'jenis'                => 'gambar_kurang_bagus',
                    'is_peringatan'        => true,
                    'menambah_pelanggaran' => false,
                    'referensi_tipe'       => 'produk',
                    'referensi_id'         => $produk->id,
                ]);

                return [
                    'ok'    => true,
                    'pesan' => "Notifikasi perbaikan foto untuk \"{$produk->nama}\" terkirim ke {$mitra->nama_usaha}.",
                ];
            }

            self::sinkronkanStatusMitra($mitra);
            $batas = self::batasPeringatan();
            $hitungan = (int) $mitra->jumlah_peringatan + 1;

            Notifikasi::create([
                'penerima_tipe'        => 'mitra',
                'penerima_id'          => $mitra->id_mitra,
                'judul'                => 'Peringatan Keras: Gambar Tidak Pantas',
                'pesan'                => "Foto produk {$produk->nama} mengandung gambar tidak pantas / tidak senonoh. Pelanggaran tercatat ({$hitungan} dari {$batas}).",
                'jenis'                => 'gambar_tidak_pantas',
                'is_peringatan'        => true,
                'menambah_pelanggaran' => true,
                'referensi_tipe'       => 'produk',
                'referensi_id'         => $produk->id,
            ]);

            $updateMitra = ['jumlah_peringatan' => $hitungan];
            $pesanTambahan = "Peringatan {$hitungan} dari {$batas}.";

            if ($hitungan > $batas) {
                $sampai = now('Asia/Jakarta')->addDays(self::durasiNonaktifMitraHari());
                $updateMitra['dinonaktifkan_sampai'] = $sampai;

                Notifikasi::create([
                    'penerima_tipe'        => 'mitra',
                    'penerima_id'          => $mitra->id_mitra,
                    'judul'                => 'Akun Mitra Dinonaktifkan Sementara',
                    'pesan'                => 'Akunmu dinonaktifkan sampai ' . self::formatTanggalJam($sampai) . ' karena beberapa kali melanggar ketentuan.',
                    'jenis'                => 'nonaktif_akun',
                    'is_peringatan'        => true,
                    'menambah_pelanggaran' => false,
                    'referensi_tipe'       => 'mitra',
                    'referensi_id'         => $mitra->id_mitra,
                ]);

                $pesanTambahan = 'Akun mitra dinonaktifkan sampai ' . self::formatTanggalJam($sampai) . '.';
            }

            $mitra->forceFill($updateMitra)->save();

            return [
                'ok'    => true,
                'pesan' => "Peringatan keras untuk \"{$produk->nama}\" terkirim ke {$mitra->nama_usaha}. {$pesanTambahan}",
            ];
        });
    }
}
