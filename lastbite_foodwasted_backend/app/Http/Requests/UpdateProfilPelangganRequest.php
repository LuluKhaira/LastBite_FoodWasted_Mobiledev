<?php

namespace App\Http\Requests;

class UpdateProfilPelangganRequest extends BaseUploadGambarRequest
{
    public function rules(): array
    {
        return [
            'name'          => 'required|string|min:2|max:100',
            'nama_pengguna' => ['nullable', 'string', 'min:3', 'max:8', 'regex:/^[A-Za-z0-9_]+$/'],
            'phone'         => 'nullable|string|max:20',
            'foto'       => self::aturanGambar(false),
            'hapus_foto' => 'nullable|boolean',
        ];
    }

    public function messages(): array
    {
        return array_merge([
            'name.required'  => 'Nama wajib diisi.',
            'name.min'       => 'Nama minimal 2 karakter.',
            'nama_pengguna.min'   => 'Nama pengguna minimal 3 karakter.',
            'nama_pengguna.max'   => 'Nama pengguna maksimal 8 karakter.',
            'nama_pengguna.regex' => 'Nama pengguna hanya boleh huruf, angka, dan garis bawah (_).',
        ], self::pesanGambar('foto'));
    }
}
