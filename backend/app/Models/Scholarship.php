<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class Scholarship extends Model
{
    use HasFactory, SoftDeletes;

    protected $fillable = [
        'slug',
        'name',
        'provider',
        'category',
        'education_level',
        'description',
        'requirements',
        'eligibility_criteria',
        'benefits',
        'registration_start',
        'deadline',
        'official_website',
        'status',
        'last_verified_at',
    ];

    protected function casts(): array
    {
        return [
            'requirements' => 'array',
            'eligibility_criteria' => 'array',
            'benefits' => 'array',
            'registration_start' => 'date:Y-m-d',
            'deadline' => 'date:Y-m-d',
            'last_verified_at' => 'datetime',
        ];
    }

    public function majors(): BelongsToMany
    {
        return $this->belongsToMany(Major::class, 'scholarship_majors')->withTimestamps();
    }

    public function savedByUsers(): BelongsToMany
    {
        return $this->belongsToMany(User::class, 'saved_scholarships')->withTimestamps();
    }
}
