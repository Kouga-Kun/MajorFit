<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class Major extends Model
{
    use HasFactory, SoftDeletes;

    protected $fillable = [
        'slug',
        'name',
        'category',
        'field_of_study',
        'degree_level',
        'short_description',
        'description',
        'core_courses',
        'required_competencies',
        'career_outlook',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'core_courses' => 'array',
            'required_competencies' => 'array',
            'is_active' => 'boolean',
        ];
    }

    public function domainProfiles(): HasMany
    {
        return $this->hasMany(MajorDomainProfile::class);
    }

    public function riasecProfiles(): HasMany
    {
        return $this->hasMany(MajorDomainProfile::class)->where('profile_type', 'riasec');
    }

    public function academicProfiles(): HasMany
    {
        return $this->hasMany(MajorDomainProfile::class)->where('profile_type', 'academic');
    }

    public function careers(): BelongsToMany
    {
        return $this->belongsToMany(Career::class, 'major_career')
            ->withPivot('relevance_note')
            ->withTimestamps();
    }

    public function studyPrograms(): HasMany
    {
        return $this->hasMany(StudyProgram::class);
    }

    public function scholarships(): BelongsToMany
    {
        return $this->belongsToMany(Scholarship::class, 'scholarship_majors')->withTimestamps();
    }

    public function savedByUsers(): BelongsToMany
    {
        return $this->belongsToMany(User::class, 'saved_majors')->withTimestamps();
    }

    public function recommendationItems(): HasMany
    {
        return $this->hasMany(RecommendationItem::class);
    }
}
