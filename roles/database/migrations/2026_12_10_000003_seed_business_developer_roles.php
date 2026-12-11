<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
return new class extends Migration
{
    public function up(): void
    {
        if (!Schema::hasTable('panel_roles')) {
            return;
        }

        $now = now();
        foreach ([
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
        if (!Schema::hasTable('panel_roles')) {
            return;
        }

        DB::table('panel_roles')->whereIn('level', [4, 5])->delete();
    }
};
