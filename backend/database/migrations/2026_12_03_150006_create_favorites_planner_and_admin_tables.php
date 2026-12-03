<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('saved_majors', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('major_id')->constrained()->cascadeOnDelete();
            $table->timestamps();

            $table->unique(['user_id', 'major_id']);
        });

        Schema::create('saved_careers', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('career_id')->constrained()->cascadeOnDelete();
            $table->timestamps();

            $table->unique(['user_id', 'career_id']);
        });

        Schema::create('saved_scholarships', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('scholarship_id')->constrained()->cascadeOnDelete();
            $table->timestamps();

            $table->unique(['user_id', 'scholarship_id']);
        });

        Schema::create('career_plans', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('title', 200);
            $table->string('plan_type', 20)->default('education')->index(); // education | career
            $table->foreignId('target_major_id')->nullable()->constrained('majors')->nullOnDelete();
            $table->foreignId('target_career_id')->nullable()->constrained('careers')->nullOnDelete();
            $table->date('target_date')->nullable();
            $table->text('description')->nullable();
            $table->string('status', 20)->default('active')->index(); // active | completed | paused
            $table->timestamps();

            $table->index(['user_id', 'status']);
        });

        Schema::create('career_plan_tasks', function (Blueprint $table) {
            $table->id();
            $table->foreignId('career_plan_id')->constrained()->cascadeOnDelete();
            $table->string('title', 200);
            $table->text('notes')->nullable();
            $table->date('due_date')->nullable();
            $table->string('priority', 20)->default('medium'); // low | medium | high
            $table->string('status', 20)->default('todo')->index(); // todo | in_progress | done
            $table->unsignedInteger('sort_order')->default(0);
            $table->timestamps();
        });

        Schema::create('admin_audit_logs', function (Blueprint $table) {
            $table->id();
            $table->foreignId('actor_id')->nullable()->constrained('users')->nullOnDelete();
            $table->string('actor_name', 160)->nullable();
            $table->string('action', 100)->index();
            $table->string('entity_type', 100)->nullable()->index();
            $table->unsignedBigInteger('entity_id')->nullable();
            $table->text('description');
            $table->json('old_values')->nullable();
            $table->json('new_values')->nullable();
            $table->string('ip_address', 45)->nullable();
            $table->text('user_agent')->nullable();
            $table->timestamp('created_at')->useCurrent()->index();
        });

        Schema::create('system_settings', function (Blueprint $table) {
            $table->id();
            $table->string('key', 100)->unique();
            $table->json('value')->nullable();
            $table->string('group', 50)->default('general')->index();
            $table->text('description')->nullable();
            $table->foreignId('updated_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('system_settings');
        Schema::dropIfExists('admin_audit_logs');
        Schema::dropIfExists('career_plan_tasks');
        Schema::dropIfExists('career_plans');
        Schema::dropIfExists('saved_scholarships');
        Schema::dropIfExists('saved_careers');
        Schema::dropIfExists('saved_majors');
    }
};
