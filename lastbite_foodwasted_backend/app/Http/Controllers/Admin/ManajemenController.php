<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Mitra;
use App\Models\User;
use App\Models\Produk;
use App\Models\Pesanan;
use App\Services\ModerasiService;
use Illuminate\Http\Request;

class ManajemenController extends Controller
{
    public function verifikasi(Request $request)
    {
        $status = $request->get('status', 'menunggu_verifikasi');

        $query = Mitra::whereNotNull('foto_ktp');

        if ($status === 'menunggu_verifikasi') {
            $query->whereIn('status_verifikasi', ['menunggu_verifikasi', 'pending']);
        } elseif ($status === 'disetujui') {
            $query->whereIn('status_verifikasi', ['disetujui', 'approved']);
        } elseif ($status === 'ditolak') {
            $query->where('status_verifikasi', 'ditolak');
        }

        $pendingMitras = $query->get()
            ->sortByDesc(fn ($m) => ($m->updated_at ?? $m->created_at)?->timestamp ?? 0)
            ->values();

        $counts = [
            'menunggu' => Mitra::whereNotNull('foto_ktp')->whereIn('status_verifikasi', ['menunggu_verifikasi', 'pending'])->count(),
            'disetujui' => Mitra::whereNotNull('foto_ktp')->whereIn('status_verifikasi', ['disetujui', 'approved'])->count(),
            'ditolak' => Mitra::whereNotNull('foto_ktp')->where('status_verifikasi', 'ditolak')->count(),
            'semua' => Mitra::whereNotNull('foto_ktp')->count(),
        ];

        return view('pages.admin.verifikasi', compact('pendingMitras', 'status', 'counts'));
    }

    public function mitra(Request $request)
    {
        $query = Mitra::with('produks')
            ->whereIn('status_verifikasi', ['disetujui', 'approved'])
            ->latest('updated_at');

        if ($request->filled('q')) {
            $q = $request->q;
            $query->where(function ($w) use ($q) {
                $w->where('nama_usaha', 'like', "%$q%")
                    ->orWhere('no_whatsapp', 'like', "%$q%")
                    ->orWhere('alamat', 'like', "%$q%");
            });
        }

        $mitras = $query->paginate(15);
        $batasPeringatan = ModerasiService::batasPeringatan();

        foreach ($mitras as $m) {
            ModerasiService::sinkronkanStatusMitra($m);
        }

        return view('pages.admin.mitra', compact('mitras', 'batasPeringatan'));
    }

    public function pengguna()
    {
        ModerasiService::prosesPesananKedaluwarsaDenganJeda();
        $users = User::latest()->paginate(15);
        $batasPeringatan = ModerasiService::batasPeringatan();

        foreach ($users as $u) {
            ModerasiService::sinkronkanStatusPelanggan($u);
        }

        return view('pages.admin.pengguna', compact('users', 'batasPeringatan'));
    }

    public function peringatanProduk(Request $request, Produk $produk)
    {
        $data = $request->validate([
            'alasan' => 'required|in:gambar_kurang_bagus,gambar_tidak_pantas',
        ], [
            'alasan.required' => 'Pilih alasan peringatan terlebih dahulu.',
            'alasan.in'       => 'Alasan peringatan tidak valid.',
        ]);

        $hasil = ModerasiService::beriPeringatanProduk($produk, $data['alasan']);

        if (! $hasil['ok']) {
            return back()->with('error', $hasil['pesan']);
        }

        return back()->with('success', $hasil['pesan']);
    }

    public function produk()
    {
        return redirect()->route('admin.mitra');
    }

    public function toggleProduk(Produk $produk)
    {
        $produk->aktif = ! $produk->aktif;
        $produk->save();

        return back()->with(
            'success',
            'Produk "' . $produk->nama . '" berhasil ' . ($produk->aktif ? 'diaktifkan kembali' : 'dinonaktifkan') . '.'
        );
    }

    public function pesanan(Request $request)
    {
        $statusFilter = $request->get('filter', 'semua');
        $q = $request->get('q');

        $query = Mitra::with(['pesanan' => function ($pq) {
            $pq->with('user')->latest();
        }])
        ->whereIn('status_verifikasi', ['disetujui', 'approved']);

        if (!empty($q)) {
            $query->where(function ($w) use ($q) {
                $w->where('nama_usaha', 'like', "%$q%")
                    ->orWhere('no_whatsapp', 'like', "%$q%")
                    ->orWhere('alamat', 'like', "%$q%")
                    ->orWhereHas('pesanan', function ($pq) use ($q) {
                        $pq->where('kode', 'like', "%$q%")
                            ->orWhere('produk', 'like', "%$q%")
                            ->orWhereHas('user', function ($uq) use ($q) {
                                $uq->where('name', 'like', "%$q%");
                            });
                    });
            });
        }

        $allMitras = $query->get()->sortByDesc(function ($m) {
            $hasOrders = $m->pesanan->count() > 0;
            $latestOrderTime = $m->pesanan->first()?->created_at?->timestamp ?? 0;
            return $hasOrders ? (10000000000 + $latestOrderTime) : ($m->created_at?->timestamp ?? 0);
        })->values();

        $counts = [
            'semua' => $allMitras->count(),
            'ada_pesanan' => $allMitras->filter(fn ($m) => $m->pesanan->count() > 0)->count(),
            'tanpa_pesanan' => $allMitras->filter(fn ($m) => $m->pesanan->count() === 0)->count(),
        ];

        if ($statusFilter === 'ada_pesanan') {
            $mitras = $allMitras->filter(fn ($m) => $m->pesanan->count() > 0)->values();
        } elseif ($statusFilter === 'tanpa_pesanan') {
            $mitras = $allMitras->filter(fn ($m) => $m->pesanan->count() === 0)->values();
        } else {
            $mitras = $allMitras;
        }

        return view('pages.admin.pesanan', compact('mitras', 'statusFilter', 'counts'));
    }

    public function laporan()
    {
        $totalMakanan = Pesanan::sum('makanan') ?? 0;
        $totalCo2 = Pesanan::sum('co2') ?? 0;
        $totalTransaksi = Pesanan::where('status', 'selesai')->count() ?? 0;

        $rekapMitra = Mitra::withCount(['pesanan as total_pesanan' => function ($q) {
            $q->where('status', 'selesai');
        }])->get()->map(function ($mitra) {
            $pesananSelesai = $mitra->pesanan()->where('status', 'selesai')->get();
            $mitra->total_kg = $pesananSelesai->sum('makanan');
            $mitra->total_pendapatan = $pesananSelesai->sum(function ($p) {
                return $p->qty * $p->harga_satuan;
            });

            return $mitra;
        });

        return view('pages.admin.laporan', compact(
            'totalMakanan',
            'totalCo2',
            'totalTransaksi',
            'rekapMitra'
        ));
    }
}