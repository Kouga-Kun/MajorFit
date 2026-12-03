<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('majors', function (Blueprint $table) {
            $table->id();
            $table->string('slug', 160)->unique();
            $table->string('name', 180)->index();
            $table->string('category', 80)->index(); // SAINTEK, SOSHUM, Vokasi, Interdisipliner
            $table->string('field_of_study', 120)->index(); // Teknologi, Kesehatan, Bisnis, Desain, dll
            $table->string('degree_level', 20)->default('S1');
            $table->string('short_description', 300)->nullable();
            $table->text('description');
            $table->json('core_courses')->nullable();
            $table->json('required_competencies')->nullable();
            $table->text('career_outlook')->nullable();
            $table->boolean('is_active')->default(true)->index();
            $table->timestamps();
            $table->softDeletes();
        });

        Schema::create('major_domain_profiles', function (Blueprint $table) {
            $table->id();
            $table->foreignId('major_id')->constrained()->cascadeOnDelete();
            $table->string('profile_type', 20)->index(); // riasec | academic
            $table->string('domain_code', 20); // R,I,A,S,E,C or NUM,VER,LOG,SPA
            $table->decimal('target_score', 6, 2)->default(50.00);
            $table->decimal('weight', 5, 2)->default(1.00);
            $table->timestamps();

            $table->unique(['major_id', 'profile_type', 'domain_code']);
        });

        Schema::create('recommendation_configs', function (Blueprint $table) {
            $table->id();
            $table->unsignedInteger('version')->unique();
            $table->decimal('interest_weight', 5, 2)->default(70.00);
            $table->decimal('academic_weight', 5, 2)->default(30.00);
            $table->string('algorithm_name', 120)->default('majorfit_cosine_attainment_v1');
            $table->text('notes')->nullable();
            $table->boolean('is_active')->default(false)->index();
            $table->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamps();
        });

        Schema::create('recommendation_runs', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('riasec_result_id')->constrained('assessment_results')->cascadeOnDelete();
            $table->foreignId('academic_result_id')->constrained('assessment_results')->cascadeOnDelete();
            $table->foreignId('config_id')->nullable()->constrained('recommendation_configs')->nullOnDelete();
            $table->unsignedInteger('algorithm_version')->default(1);
            $table->decimal('interest_weight', 5, 2)->default(70.00);
            $table->decimal('academic_weight', 5, 2)->default(30.00);
            $table->json('config_snapshot')->nullable();
            $table->timestamp('generated_at');
            $table->timestamps();

            $table->index(['user_id', 'generated_at']);
        });

        Schema::create('recommendation_items', function (Blueprint $table) {
            $table->id();
            $table->foreignId('recommendation_run_id')->constrained()->cascadeOnDelete();
            $table->foreignId('major_id')->constrained()->cascadeOnDelete();
            $table->unsignedInteger('rank')->default(1);
            $table->decimal('interest_fit_score', 6, 2)->default(0);
            $table->decimal('academic_fit_score', 6, 2)->default(0);
            $table->decimal('final_score', 6, 2)->default(0);
            $table->text('reason_summary')->nullable();
            $table->json('supporting_strengths')->nullable();
            $table->json('improvement_areas')->nullable();
            $table->json('major_snapshot')->nullable();
            $table->timestamps();

            $table->unique(['recommendation_run_id', 'major_id']);
            $table->index(['recommendation_run_id', 'rank']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('recommendation_items');
        Schema::dropIfExists('recommendation_runs');
        Schema::dropIfExists('recommendation_configs');
        Schema::dropIfExists('major_domain_profiles');
        Schema::dropIfExists('majors');
    }
};
