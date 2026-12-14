<?php

namespace App\Http\Requests;

class UpdateProfilPelangganRequest extends BaseUploadGambarRequest
{
    public function rules(): array
    {
        return [
            'name'       => 'required|string|min:2|max:100',
            'username'   => ['nullable', 'string', 'min:3', 'max:8', 'regex:/^[A-Za-z0-9_]+$/'],
            'phone'      => 'nullable|string|max:20',
            'foto'       => self::aturanGambar(false),
            'hapus_foto' => 'nullable|boolean',
        ];
    }

    public function messages(): array
    {
        return array_merge([
            'name.required'  => 'Nama wajib diisi.',
            'name.min'       => 'Nama minimal 2 karakter.',
            'username.min'   => 'Username minimal 3 karakter.',
            'username.max'   => 'Username maksimal 8 karakter.',
            'username.regex' => 'Username hanya boleh huruf, angka, dan garis bawah (_).',
        ], self::pesanGambar('foto'));
    }
}
