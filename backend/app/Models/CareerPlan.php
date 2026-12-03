<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class CareerPlan extends Model
{
    use HasFactory;

    protected $fillable = [
        'user_id',
        'title',
        'plan_type',
        'target_major_id',
        'target_career_id',
        'target_date',
        'description',
        'status',
    ];

    protected function casts(): array
    {
        return [
            'target_date' => 'date:Y-m-d',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function targetMajor(): BelongsTo
    {
        return $this->belongsTo(Major::class, 'target_major_id');
    }

    public function targetCareer(): BelongsTo
    {
        return $this->belongsTo(Career::class, 'target_career_id');
    }

    public function tasks(): HasMany
    {
        return $this->hasMany(CareerPlanTask::class)->orderBy('sort_order')->orderBy('id');
    }
}
