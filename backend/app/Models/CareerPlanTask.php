<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class CareerPlanTask extends Model
{
    use HasFactory;

    protected $fillable = [
        'career_plan_id',
        'title',
        'notes',
        'due_date',
        'priority',
        'status',
        'sort_order',
    ];

    protected function casts(): array
    {
        return [
            'due_date' => 'date:Y-m-d',
            'sort_order' => 'integer',
        ];
    }

    public function plan(): BelongsTo
    {
        return $this->belongsTo(CareerPlan::class, 'career_plan_id');
    }
}
