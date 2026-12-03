<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class RecommendationItem extends Model
{
    use HasFactory;

    protected $fillable = [
        'recommendation_run_id',
        'major_id',
        'rank',
        'interest_fit_score',
        'academic_fit_score',
        'final_score',
        'reason_summary',
        'supporting_strengths',
        'improvement_areas',
        'major_snapshot',
    ];

    protected function casts(): array
    {
        return [
            'rank' => 'integer',
            'interest_fit_score' => 'float',
            'academic_fit_score' => 'float',
            'final_score' => 'float',
            'supporting_strengths' => 'array',
            'improvement_areas' => 'array',
            'major_snapshot' => 'array',
        ];
    }

    public function run(): BelongsTo
    {
        return $this->belongsTo(RecommendationRun::class, 'recommendation_run_id');
    }

    public function major(): BelongsTo
    {
        return $this->belongsTo(Major::class);
    }
}
