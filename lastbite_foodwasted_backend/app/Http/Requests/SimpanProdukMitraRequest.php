<?php

namespace App\Http\Requests;

use App\Models\Kategori;
use App\Models\Produk;
use Illuminate\Validation\Rule;

class SimpanProdukMitraRequest extends BaseUploadGambarRequest
{
    private const KATEGORI_CADANGAN = [
        'Roti & Pastry',
        'Roti Tawar',
        'Siap Santap',
        'Sayur & Buah',
        'Olahan Dapur',
    ];

    protected function prepareForValidation(): void
    {
        $tipe = $this->input('tipe');
        $merge = [];
        if (in_array($tipe, ['olahan dapur', 'kompos', 'pakan'], true)) {
            $merge['tipe'] = 'olahan_dapur';
        }
        // Sinkronisasi stok_paket <-> stok & kuota agar backward-compatible
        $stokPaket = $this->input('stok_paket', $this->input('stok'));
        if ($stokPaket !== null && $stokPaket !== '') {
            $merge['stok_paket'] = $stokPaket;
            if (! $this->filled('stok')) {
                $merge['stok'] = $stokPaket;
            }
            if (! $this->filled('kuota')) {
                $merge['kuota'] = $stokPaket;
            }
        }
        if ($this->has('porsi_per_paket') && $this->input('porsi_per_paket') === '') {
            $merge['porsi_per_paket'] = null;
        }
        if (! empty($merge)) {
            $this->merge($merge);
        }
    }

    public function rules(): array
    {
        $skemaHarga = $this->input('skema_harga');
        if (empty($skemaHarga)) {
            $skemaHarga = ((int) $this->input('harga', 1) === 0) ? 'sedekah' : 'diskon';
        }
        $isSedekah = $skemaHarga === 'sedekah';

        $hargaRule = $isSedekah
            ? 'nullable|integer|in:0'
            : 'required|integer|min:1|lte:harga_asli';

        return [
            'phone'                      => 'required|string',
            'nama'                       => 'required|string|max:255',
            'deskripsi'                  => 'nullable|string',
            'detail_isi_paket'           => Produk::aturanDetailIsiPaket(),
            'porsi_per_paket'            => 'nullable|integer|min:1|max:100',
            'tipe'                       => 'required|string|in:dimakan,olahan_dapur',
            'kategori'                   => ['required', Rule::in($this->namaKategori())],
            'skema_harga'                => 'nullable|string|in:diskon,sedekah',
            'harga_asli'                 => $isSedekah ? 'nullable|integer|min:0|max:99999999' : 'required|integer|min:1|max:99999999',
            'harga'                      => $hargaRule,
            'stok_paket'                 => 'required|integer|min:1|max:999',
            'stok'                       => 'nullable|integer|min:1|max:999',
            'kuota'                      => 'nullable|integer|min:1|max:999',
            'waktu_mulai'                => 'required|date_format:H:i',
            'waktu_selesai'              => 'required|date_format:H:i',
            'kadaluarsa'                 => 'required_if:tipe,dimakan|nullable|date',
            'terbit'                     => 'required|boolean',
            'foto'                       => self::aturanGambar(false),
            'gambar_lama'                => 'nullable|string|max:255',
            'bersedia_dialihkan'         => 'nullable|boolean',
            'target_kategori_pengalihan' => 'nullable|string|max:255',
            'perkiraan_berat_per_paket'  => 'nullable|numeric|min:0',
        ];
    }

    public function messages(): array
    {
        return array_merge([
            'nama.required'             => 'Nama produk wajib diisi.',
            'kategori.required'         => 'Pilih kategori produk.',
            'kategori.in'               => 'Kategori tidak valid.',
            'harga_asli.required'       => 'Harga normal produk wajib diisi.',
            'harga_asli.min'            => 'Harga normal produk harus lebih dari Rp 0.',
            'harga.required'            => 'Harga rescue wajib diisi.',
            'harga.min'                 => 'Harga rescue harus lebih besar dari Rp 0.',
            'harga.lte'                 => 'Harga rescue tidak boleh melebihi harga normal produk.',
            'harga.in'                  => 'Untuk produk Sedekah, harga produk harus Rp 0.',
            'stok_paket.required'       => 'Jumlah paket tersedia wajib diisi.',
            'stok_paket.min'            => 'Jumlah paket tersedia minimal 1.',
            'porsi_per_paket.integer'   => 'Porsi per paket harus berupa angka.',
            'porsi_per_paket.min'       => 'Porsi per paket minimal 1 orang.',
            'stok.min'                  => 'Jumlah paket tersedia minimal 1.',
            'waktu_selesai.date_format' => 'Format jam batas pengambilan tidak valid.',
            'kadaluarsa.required'       => 'Tanggal dan jam kadaluarsa wajib diisi.',
            'kadaluarsa.date'           => 'Format tanggal kadaluarsa tidak valid.',
        ], self::pesanGambar('foto'));
    }

    private function namaKategori(): array
    {
        try {
            $nama = Kategori::aktif()->pluck('nama')->all();
        } catch (\Throwable $e) {
            $nama = [];
        }

        return $nama ?: self::KATEGORI_CADANGAN;
    }
}
