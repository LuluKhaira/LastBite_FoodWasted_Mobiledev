<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (
            Schema::hasTable('users')
            && Schema::hasColumn('users', 'username')
            && ! Schema::hasColumn('users', 'nama_pengguna')
        ) {
            Schema::table('users', function (Blueprint $table) {
                $table->renameColumn('username', 'nama_pengguna');
            });
        }

        if (
            Schema::hasTable('admins')
            && Schema::hasColumn('admins', 'username')
            && ! Schema::hasColumn('admins', 'nama_pengguna')
        ) {
            Schema::table('admins', function (Blueprint $table) {
                $table->renameColumn('username', 'nama_pengguna');
            });
        }
    }

    public function down(): void
    {
        if (
            Schema::hasTable('users')
            && Schema::hasColumn('users', 'nama_pengguna')
            && ! Schema::hasColumn('users', 'username')
        ) {
            Schema::table('users', function (Blueprint $table) {
                $table->renameColumn('nama_pengguna', 'username');
            });
        }

        if (
            Schema::hasTable('admins')
            && Schema::hasColumn('admins', 'nama_pengguna')
            && ! Schema::hasColumn('admins', 'username')
        ) {
            Schema::table('admins', function (Blueprint $table) {
                $table->renameColumn('nama_pengguna', 'username');
            });
        }
    }
};
