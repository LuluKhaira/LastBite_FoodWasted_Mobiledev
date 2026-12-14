<?php

namespace App\Http\Requests;

use App\Models\Kategori;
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
        if (in_array($tipe, ['olahan dapur', 'kompos', 'pakan'], true)) {
            $this->merge(['tipe' => 'olahan_dapur']);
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
            : 'required|integer|min:1|lt:harga_asli';

        return [
            'phone'                      => 'required|string',
            'nama'                       => 'required|string|max:255',
            'deskripsi'                  => 'nullable|string',
            'tipe'                       => 'required|string|in:dimakan,olahan_dapur',
            'kategori'                   => ['required', Rule::in($this->namaKategori())],
            'skema_harga'                => 'nullable|string|in:diskon,sedekah',
            'harga_asli'                 => $isSedekah ? 'nullable|integer|min:0|max:99999999' : 'required|integer|min:1|max:99999999',
            'harga'                      => $hargaRule,
            'stok'                       => 'required|integer|min:1|max:999',
            'kuota'                      => 'required|integer|min:1|max:999',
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
            'harga_asli.required'       => 'Harga asli wajib diisi.',
            'harga_asli.min'            => 'Harga asli harus lebih dari Rp 0.',
            'harga.required'            => 'Harga diskon wajib diisi.',
            'harga.min'                 => 'Harga diskon harus lebih besar dari Rp 0.',
            'harga.lt'                  => 'Harga Lastbite harus lebih hemat dari harga normal toko.',
            'harga.in'                  => 'Untuk produk Sedekah, harga produk harus Rp 0.',
            'stok.min'                  => 'Jumlah stok minimal 1.',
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
