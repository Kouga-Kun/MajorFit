<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class AssessmentQuestion extends Model
{
    use HasFactory, SoftDeletes;

    public const TYPE_LIKERT = 'likert';
    public const TYPE_MULTIPLE_CHOICE = 'multiple_choice';

    protected $fillable = [
        'assessment_id',
        'domain_id',
        'question_text',
        'question_type',
        'is_reversed',
        'weight',
        'sort_order',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'is_reversed' => 'boolean',
            'weight' => 'float',
            'sort_order' => 'integer',
            'is_active' => 'boolean',
        ];
    }

    public function assessment(): BelongsTo
    {
        return $this->belongsTo(Assessment::class);
    }

    public function domain(): BelongsTo
    {
        return $this->belongsTo(AssessmentDomain::class, 'domain_id');
    }

    public function options(): HasMany
    {
        return $this->hasMany(AssessmentOption::class, 'question_id')->orderBy('sort_order');
    }
}
