<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('universities', function (Blueprint $table) {
            $table->string('lldikti_region', 80)->nullable()->after('type')->index();
        });

        Schema::table('study_programs', function (Blueprint $table) {
            $table->index(['university_id', 'is_active', 'degree_level'], 'sp_univ_active_degree_idx');
            $table->index(['major_id', 'is_active'], 'sp_major_active_idx');
        });
    }

    public function down(): void
    {
        Schema::table('study_programs', function (Blueprint $table) {
            $table->dropIndex('sp_univ_active_degree_idx');
            $table->dropIndex('sp_major_active_idx');
        });

        Schema::table('universities', function (Blueprint $table) {
            $table->dropColumn('lldikti_region');
        });
    }
};
