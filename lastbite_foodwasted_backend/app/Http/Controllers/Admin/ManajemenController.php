<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Mitra;
use App\Models\User;
use App\Models\Produk;
use App\Models\Pesanan;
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

        return view('pages.admin.mitra', compact('mitras'));
    }

    public function pengguna()
    {
        $users = User::latest()->paginate(15);

        return view('pages.admin.pengguna', compact('users'));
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

    public function pesanan()
    {
        $pesanans = Pesanan::with(['user', 'mitra'])->latest()->paginate(20);

        return view('pages.admin.pesanan', compact('pesanans'));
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