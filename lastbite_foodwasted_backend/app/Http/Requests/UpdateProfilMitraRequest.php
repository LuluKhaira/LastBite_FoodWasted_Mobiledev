<?php

namespace App\Http\Requests;

class UpdateProfilMitraRequest extends BaseUploadGambarRequest
{
    protected function prepareForValidation(): void
    {
        $rawPhone = $this->input('phone') ?? $this->input('phoneNumber');
        if ($rawPhone !== null) {
            $this->merge(['phone' => $rawPhone]);
        }
    }

    public function rules(): array
    {
        return [
            'phone'      => 'required|string',
            'nama'       => 'required|string|min:2|max:120',
            'alamat'     => 'required|string|min:3|max:500',
            'deskripsi'  => 'nullable|string|max:250',
            'foto'       => self::aturanGambar(false),
            'hapus_foto' => 'nullable|boolean',
        ];
    }

    public function messages(): array
    {
        return array_merge([
            'nama.required'   => 'Nama toko wajib diisi.',
            'nama.min'        => 'Nama toko minimal 2 karakter.',
            'alamat.required' => 'Alamat toko wajib diisi.',
        ], self::pesanGambar('foto'));
    }
}
