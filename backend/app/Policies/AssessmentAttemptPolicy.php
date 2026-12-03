<?php

namespace App\Policies;

use App\Models\AssessmentAttempt;
use App\Models\User;

class AssessmentAttemptPolicy
{
    public function view(User $user, AssessmentAttempt $attempt): bool
    {
        return $user->id === $attempt->user_id || $user->isAdmin();
    }

    public function update(User $user, AssessmentAttempt $attempt): bool
    {
        return $user->id === $attempt->user_id && $user->isStudent();
    }
}
