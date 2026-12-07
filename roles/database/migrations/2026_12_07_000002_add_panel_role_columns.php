<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (!Schema::hasColumn('users', 'panel_role_id')) {
            Schema::table('users', function (Blueprint $table) {
                $table->unsignedBigInteger('panel_role_id')->default(0)->index();
            });
        }

        if (!Schema::hasColumn('users', 'creator_id')) {
            Schema::table('users', function (Blueprint $table) {
                $table->unsignedBigInteger('creator_id')->nullable()->index();
            });
        }
    }

    public function down(): void
    {
        if (Schema::hasColumn('users', 'panel_role_id')) {
            Schema::table('users', function (Blueprint $table) {
                $table->dropColumn('panel_role_id');
            });
        }

        if (Schema::hasColumn('users', 'creator_id')) {
            Schema::table('users', function (Blueprint $table) {
                $table->dropColumn('creator_id');
            });
        }
    }
};
