<?php

namespace App\Http\Requests;

use App\Models\Produk;

class TambahProdukRequest extends BaseUploadGambarRequest
{
    protected function prepareForValidation(): void
    {
        $merge = [];
        $stokPaket = $this->input('stok_paket', $this->input('stok'));
        if ($stokPaket !== null && $stokPaket !== '') {
            $merge['stok_paket'] = $stokPaket;
            if (! $this->filled('stok')) {
                $merge['stok'] = $stokPaket;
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
        $skemaHarga = $this->input('skema_harga') ?? (((int) $this->input('harga') === 0) ? 'sedekah' : 'diskon');
        $isSedekah = ($skemaHarga === 'sedekah') || ((int) $this->input('harga') === 0);

        return [
            'phone'                      => 'required',
            'nama'                       => 'required|string',
            'kategori'                   => 'required|string',
            'detail_isi_paket'           => Produk::aturanDetailIsiPaket(),
            'porsi_per_paket'            => 'nullable|integer|min:1|max:100',
            'harga'                      => $isSedekah ? 'nullable|numeric|in:0' : 'required|numeric|min:1|lte:harga_asli',
            'harga_asli'                 => $isSedekah ? 'nullable|numeric|min:0' : 'required|numeric|min:1',
            'stok_paket'                 => 'required|integer|min:1|max:999',
            'stok'                       => 'nullable|integer|min:1|max:999',
            'kadaluarsa'                 => 'nullable|date',
            'target_kategori_pengalihan' => 'nullable|string',
            'foto'                       => self::aturanGambar(false),
        ];
    }

    public function messages(): array
    {
        return self::pesanGambar('foto');
    }
}
