<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;

class AssessmentAttempt extends Model
{
    use HasFactory;

    public const STATUS_IN_PROGRESS = 'in_progress';
    public const STATUS_COMPLETED = 'completed';
    public const STATUS_ABANDONED = 'abandoned';

    protected $fillable = [
        'user_id',
        'assessment_id',
        'assessment_type',
        'assessment_version',
        'status',
        'current_question_index',
        'started_at',
        'expires_at',
        'last_saved_at',
        'completed_at',
    ];

    protected function casts(): array
    {
        return [
            'assessment_version' => 'integer',
            'current_question_index' => 'integer',
            'started_at' => 'datetime',
            'expires_at' => 'datetime',
            'last_saved_at' => 'datetime',
            'completed_at' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function assessment(): BelongsTo
    {
        return $this->belongsTo(Assessment::class);
    }

    public function answers(): HasMany
    {
        return $this->hasMany(AssessmentAnswer::class, 'attempt_id');
    }

    public function result(): HasOne
    {
        return $this->hasOne(AssessmentResult::class, 'attempt_id');
    }
}
