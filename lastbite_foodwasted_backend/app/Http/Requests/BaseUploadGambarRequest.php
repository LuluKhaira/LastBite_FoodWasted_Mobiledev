<?php

namespace App\Http\Requests;

use Illuminate\Contracts\Validation\Validator;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Http\Exceptions\HttpResponseException;

abstract class BaseUploadGambarRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public static function aturanGambar(bool $required = false): string
    {
        $maxKb = (int) config('upload.max_image_kb', 2048);
        $mimes = implode(',', (array) config('upload.allowed_mimes', ['jpg', 'jpeg', 'png', 'webp']));

        return ($required ? 'required' : 'nullable') . "|image|mimes:{$mimes}|max:{$maxKb}";
    }

    public static function pesanGambar(string ...$fields): array
    {
        if (empty($fields)) {
            $fields = ['foto'];
        }

        $pesan = [];
        foreach ($fields as $field) {
            $pesan["{$field}.required"] = 'Foto wajib diunggah.';
            $pesan["{$field}.image"]    = 'File yang diunggah harus berupa gambar.';
            $pesan["{$field}.mimes"]    = 'Format foto harus jpg, jpeg, png, atau webp.';
            $pesan["{$field}.max"]      = 'Ukuran foto maksimal 2 MB.';
        }

        return $pesan;
    }

    protected function failedValidation(Validator $validator): void
    {
        throw new HttpResponseException(response()->json([
            'success' => false,
            'message' => $validator->errors()->first(),
            'errors'  => $validator->errors(),
        ], 422));
    }
}
