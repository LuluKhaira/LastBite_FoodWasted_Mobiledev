<?php

namespace App\Http\Requests;

class TambahProdukRequest extends BaseUploadGambarRequest
{
    public function rules(): array
    {
        $skemaHarga = $this->input('skema_harga') ?? (((int) $this->input('harga') === 0) ? 'sedekah' : 'diskon');
        $isSedekah = ($skemaHarga === 'sedekah') || ((int) $this->input('harga') === 0);

        return [
            'phone'                      => 'required',
            'nama'                       => 'required|string',
            'kategori'                   => 'required|string',
            'harga'                      => $isSedekah ? 'nullable|numeric|in:0' : 'required|numeric|min:1|lte:harga_asli',
            'harga_asli'                 => $isSedekah ? 'nullable|numeric|min:0' : 'required|numeric|min:1',
            'stok'                       => 'required|numeric',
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
