<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('assessments', function (Blueprint $table) {
            $table->id();
            $table->string('type', 20)->index(); // riasec | academic
            $table->string('code', 60)->index();
            $table->string('title', 180);
            $table->text('description')->nullable();
            $table->text('instructions')->nullable();
            $table->unsignedInteger('version')->default(1);
            $table->unsignedInteger('duration_minutes')->nullable();
            $table->boolean('is_active')->default(true)->index();
            $table->timestamp('archived_at')->nullable();
            $table->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamps();
            $table->softDeletes();

            $table->unique(['code', 'version']);
        });

        Schema::create('assessment_domains', function (Blueprint $table) {
            $table->id();
            $table->foreignId('assessment_id')->constrained()->cascadeOnDelete();
            $table->string('code', 20); // R,I,A,S,E,C or NUM,VER,LOG,SPA
            $table->string('name', 120);
            $table->text('description')->nullable();
            $table->decimal('weight', 5, 2)->default(1.00);
            $table->unsignedInteger('sort_order')->default(0);
            $table->timestamps();

            $table->unique(['assessment_id', 'code']);
        });

        Schema::create('assessment_questions', function (Blueprint $table) {
            $table->id();
            $table->foreignId('assessment_id')->constrained()->cascadeOnDelete();
            $table->foreignId('domain_id')->constrained('assessment_domains')->cascadeOnDelete();
            $table->text('question_text');
            $table->string('question_type', 30)->default('likert'); // likert | multiple_choice
            $table->boolean('is_reversed')->default(false);
            $table->decimal('weight', 5, 2)->default(1.00);
            $table->unsignedInteger('sort_order')->default(0);
            $table->boolean('is_active')->default(true)->index();
            $table->timestamps();
            $table->softDeletes();

            $table->index(['assessment_id', 'sort_order']);
        });

        Schema::create('assessment_options', function (Blueprint $table) {
            $table->id();
            $table->foreignId('question_id')->constrained('assessment_questions')->cascadeOnDelete();
            $table->string('option_label', 20); // A,B,C,D or 1..5
            $table->text('option_text');
            $table->integer('score_value')->default(0);
            $table->boolean('is_correct')->default(false);
            $table->unsignedInteger('sort_order')->default(0);
            $table->timestamps();

            $table->index(['question_id', 'sort_order']);
        });

        Schema::create('assessment_attempts', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('assessment_id')->constrained()->cascadeOnDelete();
            $table->string('assessment_type', 20)->index();
            $table->unsignedInteger('assessment_version')->default(1);
            $table->string('status', 20)->default('in_progress')->index(); // in_progress | completed | abandoned
            $table->unsignedInteger('current_question_index')->default(0);
            $table->timestamp('started_at');
            $table->timestamp('expires_at')->nullable();
            $table->timestamp('last_saved_at')->nullable();
            $table->timestamp('completed_at')->nullable();
            $table->timestamps();

            $table->index(['user_id', 'assessment_type', 'status']);
        });

        Schema::create('assessment_answers', function (Blueprint $table) {
            $table->id();
            $table->foreignId('attempt_id')->constrained('assessment_attempts')->cascadeOnDelete();
            $table->foreignId('question_id')->constrained('assessment_questions')->cascadeOnDelete();
            $table->foreignId('option_id')->nullable()->constrained('assessment_options')->nullOnDelete();
            $table->unsignedTinyInteger('likert_value')->nullable();
            $table->boolean('is_correct')->nullable();
            $table->decimal('earned_score', 8, 2)->nullable();
            $table->timestamps();

            $table->unique(['attempt_id', 'question_id']);
        });

        Schema::create('assessment_results', function (Blueprint $table) {
            $table->id();
            $table->foreignId('attempt_id')->unique()->constrained('assessment_attempts')->cascadeOnDelete();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('assessment_id')->constrained()->cascadeOnDelete();
            $table->string('assessment_type', 20)->index();
            $table->unsignedInteger('assessment_version')->default(1);
            $table->decimal('overall_score', 6, 2)->default(0);
            $table->string('riasec_code', 10)->nullable()->index();
            $table->json('top_domains')->nullable();
            $table->text('summary')->nullable();
            $table->json('interpretation')->nullable();
            $table->timestamp('calculated_at');
            $table->timestamps();

            $table->index(['user_id', 'assessment_type', 'calculated_at']);
        });

        Schema::create('assessment_result_details', function (Blueprint $table) {
            $table->id();
            $table->foreignId('result_id')->constrained('assessment_results')->cascadeOnDelete();
            $table->foreignId('domain_id')->nullable()->constrained('assessment_domains')->nullOnDelete();
            $table->string('domain_code', 20);
            $table->string('domain_name', 120);
            $table->decimal('raw_score', 8, 2)->default(0);
            $table->decimal('max_score', 8, 2)->default(0);
            $table->decimal('normalized_score', 6, 2)->default(0);
            $table->unsignedInteger('rank')->default(1);
            $table->text('interpretation')->nullable();
            $table->timestamps();

            $table->unique(['result_id', 'domain_code']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('assessment_result_details');
        Schema::dropIfExists('assessment_results');
        Schema::dropIfExists('assessment_answers');
        Schema::dropIfExists('assessment_attempts');
        Schema::dropIfExists('assessment_options');
        Schema::dropIfExists('assessment_questions');
        Schema::dropIfExists('assessment_domains');
        Schema::dropIfExists('assessments');
    }
};
