<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class RecommendationRun extends Model
{
    use HasFactory;

    protected $fillable = [
        'user_id',
        'riasec_result_id',
        'academic_result_id',
        'config_id',
        'algorithm_version',
        'interest_weight',
        'academic_weight',
        'config_snapshot',
        'generated_at',
    ];

    protected function casts(): array
    {
        return [
            'algorithm_version' => 'integer',
            'interest_weight' => 'float',
            'academic_weight' => 'float',
            'config_snapshot' => 'array',
            'generated_at' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function riasecResult(): BelongsTo
    {
        return $this->belongsTo(AssessmentResult::class, 'riasec_result_id');
    }

    public function academicResult(): BelongsTo
    {
        return $this->belongsTo(AssessmentResult::class, 'academic_result_id');
    }

    public function config(): BelongsTo
    {
        return $this->belongsTo(RecommendationConfig::class, 'config_id');
    }

    public function items(): HasMany
    {
        return $this->hasMany(RecommendationItem::class)->orderBy('rank');
    }
}
