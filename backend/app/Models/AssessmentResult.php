<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class AssessmentResult extends Model
{
    use HasFactory;

    protected $fillable = [
        'attempt_id',
        'user_id',
        'assessment_id',
        'assessment_type',
        'assessment_version',
        'overall_score',
        'riasec_code',
        'top_domains',
        'summary',
        'interpretation',
        'calculated_at',
    ];

    protected function casts(): array
    {
        return [
            'assessment_version' => 'integer',
            'overall_score' => 'float',
            'top_domains' => 'array',
            'interpretation' => 'array',
            'calculated_at' => 'datetime',
        ];
    }

    public function attempt(): BelongsTo
    {
        return $this->belongsTo(AssessmentAttempt::class, 'attempt_id');
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function assessment(): BelongsTo
    {
        return $this->belongsTo(Assessment::class);
    }

    public function details(): HasMany
    {
        return $this->hasMany(AssessmentResultDetail::class, 'result_id')->orderBy('rank');
    }
}
