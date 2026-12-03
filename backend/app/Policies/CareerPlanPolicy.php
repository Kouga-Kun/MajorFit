<?php

namespace App\Policies;

use App\Models\CareerPlan;
use App\Models\User;

class CareerPlanPolicy
{
    public function view(User $user, CareerPlan $plan): bool
    {
        return $user->id === $plan->user_id;
    }

    public function update(User $user, CareerPlan $plan): bool
    {
        return $user->id === $plan->user_id;
    }

    public function delete(User $user, CareerPlan $plan): bool
    {
        return $user->id === $plan->user_id;
    }
}
