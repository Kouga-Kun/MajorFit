<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('student_profiles', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->unique()->constrained()->cascadeOnDelete();
            $table->string('education_level', 10)->default('SMA')->index(); // SMA | SMK
            $table->string('school_name', 180)->nullable()->index();
            $table->string('grade_level', 10)->default('12')->index(); // 10 | 11 | 12
            $table->string('major_track', 100)->nullable(); // IPA, IPS, RPL, TKJ, AKL, etc.
            $table->string('phone', 30)->nullable();
            $table->string('city', 120)->nullable();
            $table->string('province', 120)->nullable();
            $table->date('birth_date')->nullable();
            $table->unsignedSmallInteger('target_graduation_year')->nullable();
            $table->text('bio')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('student_profiles');
    }
};
