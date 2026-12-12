<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Mitra;
use App\Models\Ulasan;
use Illuminate\Http\Request;

class TokoController extends Controller
{
    /**
     * GET /api/toko/{idMitra}
     * Informasi publik Detail Toko untuk halaman pelanggan.
     */
    public function show(Request $request, int $idMitra)
    {
        $mitra = Mitra::find($idMitra);
        if (! $mitra) {
            return response()->json([
                'success' => false,
                'message' => 'Toko tidak ditemukan.',
            ], 404);
        }

        $namaUsaha = trim((string) ($mitra->nama_usaha ?? '')) ?: 'Toko';
        $inisial = trim((string) ($mitra->inisial ?? ''));
        if ($inisial === '') {
            $inisial = mb_strtoupper(mb_substr($namaUsaha, 0, 1, 'UTF-8'), 'UTF-8');
        }

        $jumlahProduk = (int) $mitra->produks()
            ->where('draf', false)
            ->count();

        $ulasanQuery = Ulasan::where('id_mitra', $idMitra);
        $jumlahPenilaian = (int) (clone $ulasanQuery)->count();
        $rataRata = $jumlahPenilaian > 0
            ? round((float) (clone $ulasanQuery)->avg('rating'), 1)
            : 0.0;

        $sertifikat = $this->infoSertifikat($mitra, $request);

        $fotoRaw = ltrim(trim((string) ($mitra->foto_profil ?? '')), '/');
        $fotoUrl = null;
        if ($fotoRaw !== '') {
            if (str_starts_with($fotoRaw, 'http://') || str_starts_with($fotoRaw, 'https://')) {
                $fotoUrl = $fotoRaw;
            } else {
                if (str_starts_with($fotoRaw, 'storage/')) {
                    $fotoRaw = substr($fotoRaw, 8);
                }
                $fotoUrl = $request->root() . '/api/foto/' . $fotoRaw;
            }
        }

        return response()->json([
            'data' => [
                'id_mitra'               => $mitra->id_mitra,
                'nama_usaha'             => $namaUsaha,
                'inisial'                => $inisial,
                'foto_profil'            => $fotoUrl,
                'alamat'                 => $mitra->alamat,
                'deskripsi'              => $mitra->deskripsi,
                'jumlah_produk'          => $jumlahProduk,
                'rata_rata_penilaian'    => $rataRata,
                'jumlah_penilaian'       => $jumlahPenilaian,
                'sertifikat_halal_ada'   => $sertifikat['ada'],
                'sertifikat_halal_tipe'  => $sertifikat['tipe'],
                'sertifikat_halal_url'   => $sertifikat['url'],
            ],
        ]);
    }

    /**
     * GET /api/toko/{idMitra}/sertifikat-halal
     * Mengirim file sertifikat halal (gambar / PDF) milik mitra secara aman.
     */
    public function sertifikatHalal(int $idMitra)
    {
        $mitra = Mitra::find($idMitra);
        if (! $mitra) {
            return response()->json(['message' => 'Toko tidak ditemukan.'], 404);
        }

        $filePath = $this->cariFileSertifikat($mitra);
        if (! $filePath) {
            return response()->json(['message' => 'Sertifikat halal belum tersedia.'], 404);
        }

        $content = @file_get_contents($filePath);
        if ($content === false) {
            return response()->json(['message' => 'Gagal membaca file sertifikat halal.'], 500);
        }

        $mimeType = mime_content_type($filePath) ?: 'application/octet-stream';
        $namaFile = basename($filePath);

        return response($content, 200, [
            'Content-Type'                => $mimeType,
            'Content-Length'              => strlen($content),
            'Content-Disposition'         => 'inline; filename="' . $namaFile . '"',
            'Access-Control-Allow-Origin' => '*',
            'Cache-Control'               => 'public, max-age=86400',
        ]);
    }

    private function infoSertifikat(Mitra $mitra, Request $request): array
    {
        $raw = trim((string) ($mitra->sertifikat_halal ?? ''));
        if ($raw === '') {
            return ['ada' => false, 'tipe' => null, 'url' => null];
        }

        if (str_starts_with($raw, 'http://') || str_starts_with($raw, 'https://')) {
            $ext = strtolower((string) pathinfo(parse_url($raw, PHP_URL_PATH) ?? '', PATHINFO_EXTENSION));
            return [
                'ada'  => true,
                'tipe' => $ext === 'pdf' ? 'pdf' : 'gambar',
                'url'  => $raw,
            ];
        }

        $filePath = $this->cariFileSertifikat($mitra);
        if (! $filePath) {
            return ['ada' => false, 'tipe' => null, 'url' => null];
        }

        $ext = strtolower((string) pathinfo($filePath, PATHINFO_EXTENSION));
        $mime = mime_content_type($filePath) ?: '';
        $isPdf = $ext === 'pdf' || str_contains($mime, 'pdf');

        $root = rtrim((string) $request->root(), '/');
        $url = ($root !== '' ? $root : rtrim(url('/'), '/'))
            . '/api/toko/' . $mitra->id_mitra . '/sertifikat-halal';

        return [
            'ada'  => true,
            'tipe' => $isPdf ? 'pdf' : 'gambar',
            'url'  => $url,
        ];
    }

    private function cariFileSertifikat(Mitra $mitra): ?string
    {
        $raw = trim((string) ($mitra->sertifikat_halal ?? ''));
        if ($raw === '' || str_starts_with($raw, 'http://') || str_starts_with($raw, 'https://')) {
            return null;
        }

        $path = ltrim($raw, '/');
        if (str_starts_with($path, 'storage/')) {
            $path = substr($path, 8);
        }

        $candidates = [
            storage_path('app/public/' . $path),
            storage_path('app/private/' . $path),
            storage_path('app/' . $path),
            public_path('storage/' . $path),
        ];

        foreach ($candidates as $filePath) {
            if (file_exists($filePath) && ! is_dir($filePath)) {
                return $filePath;
            }
        }

        return null;
    }
}
