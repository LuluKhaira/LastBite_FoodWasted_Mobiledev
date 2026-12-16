<?php

namespace Database\Seeders;

use App\Models\Admin;
use Illuminate\Database\Seeder;

class AdminSeeder extends Seeder
{
    public function run(): void
    {
        Admin::updateOrCreate(
            ['nama_pengguna' => 'admin_lastbite'],
            ['password' => 'admin123']
        );
    }
}