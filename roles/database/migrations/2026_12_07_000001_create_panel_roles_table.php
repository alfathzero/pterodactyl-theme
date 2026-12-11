<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (!Schema::hasTable('panel_roles')) {
            Schema::create('panel_roles', function (Blueprint $table) {
                $table->id();
                $table->string('name', 191);
                $table->unsignedInteger('level')->unique();
                $table->boolean('is_system')->default(true);
                $table->timestamps();
            });
        }

        $now = now();
        foreach ([
            1 => 'Admin Panel',
            2 => 'Partner Panel',
            3 => 'Owner Panel',
            4 => 'Business Panel',
            5 => 'Developer Panel',
        ] as $level => $name) {
            if (!DB::table('panel_roles')->where('level', $level)->exists()) {
                DB::table('panel_roles')->insert([
                    'name' => $name,
                    'level' => $level,
                    'is_system' => true,
                    'created_at' => $now,
                    'updated_at' => $now,
                ]);
            }
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('panel_roles');
    }
};
