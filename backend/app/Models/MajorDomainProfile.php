<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class MajorDomainProfile extends Model
{
    use HasFactory;

    protected $fillable = [
        'major_id',
        'profile_type',
        'domain_code',
        'target_score',
        'weight',
    ];

    protected function casts(): array
    {
        return [
            'target_score' => 'float',
            'weight' => 'float',
        ];
    }

    public function major(): BelongsTo
    {
        return $this->belongsTo(Major::class);
    }
}
