<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Kategori;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class KategoriController extends Controller
{
    private const VIEW = 'pages.admin.kategori';

    public function index()
    {
        $kategoris = Kategori::with('tujuan')
            ->orderByRaw("FIELD(tipe, 'dimakan', 'olahan_dapur')")
            ->orderBy('urutan')
            ->orderBy('nama')
            ->get();

        // Jumlah produk AKTIF per kategori (key = id kategori)
        $jumlahProduk = DB::table('produks')
            ->where('aktif', true)
            ->whereNotNull('kategori_id')
            ->select('kategori_id', DB::raw('COUNT(*) as total'))
            ->groupBy('kategori_id')
            ->pluck('total', 'kategori_id')
            ->all();

        $opsiTujuan = Kategori::aktif()
            ->where('tipe', 'olahan_dapur')
            ->orderBy('urutan')->orderBy('nama')
            ->get();

        $kuotaAktif = [
            'dimakan'      => Kategori::jumlahAktifPerTipe('dimakan'),
            'olahan_dapur' => Kategori::jumlahAktifPerTipe('olahan_dapur'),
        ];
        $batasAktif = Kategori::MAX_AKTIF_PER_TIPE;

        return view(self::VIEW, compact('kategoris', 'jumlahProduk', 'opsiTujuan', 'kuotaAktif', 'batasAktif'));
    }

    private function pesanJikaKuotaPenuh(string $tipe, ?int $ignoreId = null): ?string
    {
        $jumlah = Kategori::where('aktif', true)
            ->where('tipe', $tipe)
            ->when($ignoreId !== null, fn ($q) => $q->where('id', '!=', $ignoreId))
            ->lockForUpdate()
            ->count();

        if ($jumlah >= Kategori::MAX_AKTIF_PER_TIPE) {
            $label = Kategori::labelTipe($tipe);
            return "Kategori {$label} sudah mencapai batas maksimal " . Kategori::MAX_AKTIF_PER_TIPE . '.';
        }

        return null;
    }

    private function aturanNamaUnik(?int $ignoreId = null): \Closure
    {
        return function (string $attribute, mixed $value, \Closure $fail) use ($ignoreId) {
            $normal = mb_strtolower(trim((string) $value));
            $duplikat = Kategori::query()
                ->when($ignoreId !== null, fn ($q) => $q->where('id', '!=', $ignoreId))
                ->whereRaw('LOWER(TRIM(nama)) = ?', [$normal])
                ->exists();

            if ($duplikat) {
                $fail('Nama kategori sudah digunakan oleh kategori lain (tidak boleh sama meski berbeda huruf besar/kecil).');
            }
        };
    }

    public function store(Request $request)
    {
        $data = $request->validate([
            'nama'                => ['required', 'string', 'max:100', 'unique:kategoris,nama', $this->aturanNamaUnik()],
            'tipe'                => ['required', Rule::in(Kategori::TIPE)],
            'icon'                => ['nullable', 'string', 'max:16'],
            'tujuan_id'           => ['nullable', 'integer', Rule::exists('kategoris', 'id')->where('tipe', 'olahan_dapur')],
            'harga_per_kg'        => ['nullable', 'integer', 'min:0', 'max:99999999'],
            'peringatan_sensitif' => ['nullable', 'boolean'],
            'pesan_peringatan'    => ['nullable', 'string', 'max:500'],
        ], [
            'nama.required'    => 'Nama kategori wajib diisi.',
            'nama.unique'      => 'Nama kategori sudah dipakai.',
            'tipe.required'    => 'Pilih tipe kategori.',
            'icon.max'         => 'Ikon terlalu panjang, cukup satu emoji.',
            'tujuan_id.exists' => 'Tujuan pengalihan harus kategori olahan dapur.',
            'harga_per_kg.min' => 'Harga per kg minimal Rp 0.',
            'pesan_peringatan.max' => 'Pesan peringatan maksimal 500 karakter.',
        ]);

        $isPengalihan = $data['tipe'] === 'olahan_dapur';
        $hargaPerKg = $isPengalihan ? (int) ($request->harga_per_kg ?? 0) : 0;

        $errorKuota = DB::transaction(function () use ($data, $hargaPerKg, $request) {
            if ($err = $this->pesanJikaKuotaPenuh($data['tipe'])) {
                return $err;
            }

            Kategori::create([
                'nama'                => trim($data['nama']),
                'tipe'                => $data['tipe'],
                'icon'                => trim((string) ($data['icon'] ?? '')) ?: null,
                'tujuan_id'           => $data['tipe'] === 'dimakan' ? ($data['tujuan_id'] ?? null) : null,
                'harga_per_kg'        => $hargaPerKg,
                'urutan'              => ((int) Kategori::max('urutan')) + 1,
                'aktif'               => true,
                'peringatan_sensitif' => $request->boolean('peringatan_sensitif'),
                'pesan_peringatan'    => trim((string) ($data['pesan_peringatan'] ?? '')) ?: null,
            ]);

            return null;
        });

        if ($errorKuota !== null) {
            return back()->withInput()->with('error', $errorKuota);
        }

        return back()->with('success', 'Kategori berhasil ditambahkan.');
    }

    public function update(Request $request, $id)
    {
        $kategori = Kategori::findOrFail($id);

        $data = $request->validate([
            'nama'                => ['required', 'string', 'max:100', Rule::unique('kategoris', 'nama')->ignore($kategori->id), $this->aturanNamaUnik($kategori->id)],
            'tipe'                => ['required', Rule::in(Kategori::TIPE)],
            'urutan'              => ['nullable', 'integer', 'min:0', 'max:999'],
            'icon'                => ['nullable', 'string', 'max:16'],
            'tujuan_id'           => ['nullable', 'integer', Rule::exists('kategoris', 'id')->where('tipe', 'olahan_dapur')],
            'harga_per_kg'        => ['nullable', 'integer', 'min:0', 'max:99999999'],
            'peringatan_sensitif' => ['nullable', 'boolean'],
            'pesan_peringatan'    => ['nullable', 'string', 'max:500'],
        ], [
            'nama.unique'          => 'Nama kategori sudah dipakai.',
            'tipe.required'        => 'Pilih tipe kategori.',
            'icon.max'             => 'Ikon terlalu panjang, cukup satu emoji.',
            'tujuan_id.exists'     => 'Tujuan pengalihan harus kategori olahan dapur.',
            'harga_per_kg.min'     => 'Harga per kg minimal Rp 0.',
            'pesan_peringatan.max' => 'Pesan peringatan maksimal 500 karakter.',
        ]);

        $lama = $kategori->nama;
        $baru = trim($data['nama']);
        $tipeLama = $kategori->tipe;
        $tipeBaru = $data['tipe'];
        $hargaPerKg = $tipeBaru === 'olahan_dapur'
            ? (int) ($request->harga_per_kg ?? $kategori->harga_per_kg ?? 0)
            : 0;

        $errorKuota = DB::transaction(function () use ($kategori, $request, $data, $lama, $baru, $tipeLama, $tipeBaru, $hargaPerKg) {
            if ($kategori->aktif && $tipeBaru !== $tipeLama) {
                if ($err = $this->pesanJikaKuotaPenuh($tipeBaru, $kategori->id)) {
                    return $err;
                }
            }

            $kategori->update([
                'nama'                => $baru,
                'tipe'                => $tipeBaru,
                'urutan'              => $data['urutan'] ?? $kategori->urutan,
                'icon'                => trim((string) ($data['icon'] ?? '')) ?: null,
                'tujuan_id'           => $tipeBaru === 'dimakan' ? ($data['tujuan_id'] ?? null) : null,
                'harga_per_kg'        => $hargaPerKg,
                'peringatan_sensitif' => $request->boolean('peringatan_sensitif'),
                'pesan_peringatan'    => trim((string) ($data['pesan_peringatan'] ?? '')) ?: null,
            ]);

            // Selama masa transisi, kolom teks lama & tipe produk ikut diperbarui
            if ($lama !== $baru) {
                DB::table('produks')->where('kategori_id', $kategori->id)->update(['kategori' => $baru]);
                DB::table('produks')->where('kategori_asli_id', $kategori->id)->update(['kategori_asli' => $baru]);
                DB::table('produks')->where('target_kategori_id', $kategori->id)->update(['target_kategori_pengalihan' => $baru]);
            }
            if ($tipeLama !== $tipeBaru) {
                DB::table('produks')->where('kategori_id', $kategori->id)->update(['tipe' => $tipeBaru]);
            }

            return null;
        });

        if ($errorKuota !== null) {
            return back()->with('error', $errorKuota);
        }

        return back()->with('success', 'Kategori berhasil diperbarui.');
    }

    public function destroy($id)
    {
        $kategori = Kategori::findOrFail($id);

        $terpakaiProduk = DB::table('produks')
            ->where('kategori_id', $kategori->id)
            ->orWhere('kategori_asli_id', $kategori->id)
            ->orWhere('target_kategori_id', $kategori->id)
            ->exists();

        if ($terpakaiProduk) {
            return back()->with('error', "Kategori \"{$kategori->nama}\" tidak dapat dihapus karena masih digunakan oleh produk.");
        }

        if (Kategori::where('tujuan_id', $kategori->id)->exists()) {
            return back()->with('error', "Kategori \"{$kategori->nama}\" tidak dapat dihapus karena masih dijadikan tujuan pengalihan oleh kategori lain.");
        }

        try {
            $kategori->delete();
            return back()->with('success', "Kategori \"{$kategori->nama}\" berhasil dihapus.");
        } catch (\Illuminate\Database\QueryException $e) {
            return back()->with('error', "Kategori \"{$kategori->nama}\" tidak dapat dihapus karena masih memiliki keterkaitan data.");
        }
    }

    public function toggle($id)
    {
        $kategori = Kategori::findOrFail($id);

        // Kategori tujuan (olahan_dapur) tidak boleh dinonaktifkan selama masih dipakai kategori makanan aktif
        if ($kategori->aktif && $kategori->tipe === 'olahan_dapur') {
            $dipakai = Kategori::aktif()->where('tujuan_id', $kategori->id)->pluck('nama');
            if ($dipakai->isNotEmpty()) {
                return back()->with('error', "Kategori \"{$kategori->nama}\" masih menjadi tujuan pengalihan dari: "
                    . $dipakai->implode(', ') . '. Pindahkan tujuannya dulu.');
            }
        }

        if (! $kategori->aktif) {
            $errorKuota = DB::transaction(fn () => $this->pesanJikaKuotaPenuh($kategori->tipe, $kategori->id));
            if ($errorKuota !== null) {
                return back()->with('error', $errorKuota);
            }
        }

        $kategori->update(['aktif' => ! $kategori->aktif]);

        return back()->with('success', $kategori->aktif
            ? "Kategori {$kategori->nama} diaktifkan."
            : "Kategori {$kategori->nama} dinonaktifkan. Produk lama tetap aman.");
    }

    public function toggleSensitif($id)
    {
        $kategori = Kategori::findOrFail($id);
        $kategori->update(['peringatan_sensitif' => ! $kategori->peringatan_sensitif]);

        return back()->with('success', $kategori->peringatan_sensitif
            ? "Peringatan sensitif untuk kategori \"{$kategori->nama}\" diaktifkan."
            : "Peringatan sensitif untuk kategori \"{$kategori->nama}\" dimatikan.");
    }
}