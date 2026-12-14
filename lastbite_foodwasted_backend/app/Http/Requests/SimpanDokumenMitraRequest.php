<?php

namespace App\Http\Requests;

class SimpanDokumenMitraRequest extends BaseUploadGambarRequest
{
    public function rules(): array
    {
        return [
            'phone'            => 'required|string',
            'foto_ktp'         => self::aturanGambar(true),
            'foto_npwp'        => self::aturanGambar(false),
            'sertifikat_halal' => self::aturanGambar(false),
        ];
    }

    public function messages(): array
    {
        return array_merge([
            'phone.required'    => 'Nomor WhatsApp mitra wajib diisi.',
            'foto_ktp.required' => 'Foto KTP wajib diunggah.',
        ], self::pesanGambar('foto_ktp', 'foto_npwp', 'sertifikat_halal'));
    }
}
