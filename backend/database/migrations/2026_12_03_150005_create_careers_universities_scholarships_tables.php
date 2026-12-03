<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('careers', function (Blueprint $table) {
            $table->id();
            $table->string('slug', 160)->unique();
            $table->string('title', 180)->index();
            $table->string('category', 100)->index();
            $table->text('description');
            $table->json('responsibilities')->nullable();
            $table->json('required_skills')->nullable();
            $table->text('education_requirements')->nullable();
            $table->json('career_path')->nullable();
            $table->text('growth_outlook')->nullable();
            $table->boolean('is_active')->default(true)->index();
            $table->timestamps();
            $table->softDeletes();
        });

        Schema::create('major_career', function (Blueprint $table) {
            $table->id();
            $table->foreignId('major_id')->constrained()->cascadeOnDelete();
            $table->foreignId('career_id')->constrained()->cascadeOnDelete();
            $table->string('relevance_note', 255)->nullable();
            $table->timestamps();

            $table->unique(['major_id', 'career_id']);
        });

        Schema::create('universities', function (Blueprint $table) {
            $table->id();
            $table->string('slug', 160)->unique();
            $table->string('name', 200)->index();
            $table->string('short_name', 40)->nullable();
            $table->string('logo_url')->nullable();
            $table->string('location_city', 120)->index();
            $table->string('location_province', 120)->index();
            $table->string('type', 40)->index(); // PTN | PTS | PTK | Politeknik
            $table->text('description');
            $table->string('official_website')->nullable();
            $table->string('contact_email', 160)->nullable();
            $table->string('contact_phone', 60)->nullable();
            $table->boolean('is_active')->default(true)->index();
            $table->timestamps();
            $table->softDeletes();
        });

        Schema::create('study_programs', function (Blueprint $table) {
            $table->id();
            $table->foreignId('university_id')->constrained()->cascadeOnDelete();
            $table->foreignId('major_id')->nullable()->constrained()->nullOnDelete();
            $table->string('name', 200)->index();
            $table->string('degree_level', 20)->default('S1')->index();
            $table->string('faculty', 180)->nullable();
            $table->text('description')->nullable();
            $table->string('official_url')->nullable();
            $table->boolean('is_active')->default(true)->index();
            $table->timestamps();
            $table->softDeletes();
        });

        Schema::create('scholarships', function (Blueprint $table) {
            $table->id();
            $table->string('slug', 160)->unique();
            $table->string('name', 200)->index();
            $table->string('provider', 180)->index();
            $table->string('category', 80)->index(); // Pemerintah | Swasta | Internasional | Universitas
            $table->string('education_level', 80)->index();
            $table->text('description');
            $table->json('requirements')->nullable();
            $table->json('eligibility_criteria')->nullable();
            $table->json('benefits')->nullable();
            $table->date('registration_start')->nullable();
            $table->date('deadline')->nullable()->index();
            $table->string('official_website')->nullable();
            $table->string('status', 20)->default('open')->index(); // open | upcoming | closed | archived
            $table->timestamp('last_verified_at')->nullable();
            $table->timestamps();
            $table->softDeletes();
        });

        Schema::create('scholarship_majors', function (Blueprint $table) {
            $table->id();
            $table->foreignId('scholarship_id')->constrained()->cascadeOnDelete();
            $table->foreignId('major_id')->constrained()->cascadeOnDelete();
            $table->timestamps();

            $table->unique(['scholarship_id', 'major_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('scholarship_majors');
        Schema::dropIfExists('scholarships');
        Schema::dropIfExists('study_programs');
        Schema::dropIfExists('universities');
        Schema::dropIfExists('major_career');
        Schema::dropIfExists('careers');
    }
};
