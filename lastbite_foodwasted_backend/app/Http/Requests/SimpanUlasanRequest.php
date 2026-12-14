<?php

namespace App\Http\Requests;

class SimpanUlasanRequest extends BaseUploadGambarRequest
{
    public function rules(): array
    {
        return [
            'kode_pesanan'   => 'nullable|string',
            'id_pesanan'     => 'nullable|integer',
            'rating'         => 'required|integer|min:1|max:5',
            'komentar'       => 'nullable|string|max:500',
            'ulasan'         => 'nullable|string|max:500',
            'tag'            => 'nullable|array|max:10',
            'tag.*'          => 'string|max:100',
            'tampilkan_nama' => 'nullable|boolean',
            'foto'           => self::aturanGambar(false),
        ];
    }

    public function messages(): array
    {
        return array_merge([
            'rating.required' => 'Pilih bintang 1 sampai 5 terlebih dahulu.',
            'rating.min'      => 'Rating minimal 1 bintang.',
            'rating.max'      => 'Rating maksimal 5 bintang.',
            'komentar.max'    => 'Komentar maksimal 500 karakter.',
            'ulasan.max'      => 'Komentar maksimal 500 karakter.',
        ], self::pesanGambar('foto'));
    }
}
