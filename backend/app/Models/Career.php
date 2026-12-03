<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class Career extends Model
{
    use HasFactory, SoftDeletes;

    protected $fillable = [
        'slug',
        'title',
        'category',
        'description',
        'responsibilities',
        'required_skills',
        'education_requirements',
        'career_path',
        'growth_outlook',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'responsibilities' => 'array',
            'required_skills' => 'array',
            'career_path' => 'array',
            'is_active' => 'boolean',
        ];
    }

    public function majors(): BelongsToMany
    {
        return $this->belongsToMany(Major::class, 'major_career')
            ->withPivot('relevance_note')
            ->withTimestamps();
    }

    public function savedByUsers(): BelongsToMany
    {
        return $this->belongsToMany(User::class, 'saved_careers')->withTimestamps();
    }
}
