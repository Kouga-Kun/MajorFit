<?php

namespace App\Providers;

use App\Models\AssessmentAttempt;
use App\Models\CareerPlan;
use App\Policies\AssessmentAttemptPolicy;
use App\Policies\CareerPlanPolicy;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Gate;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        //
    }

    public function boot(): void
    {
        Gate::policy(AssessmentAttempt::class, AssessmentAttemptPolicy::class);
        Gate::policy(CareerPlan::class, CareerPlanPolicy::class);

        RateLimiter::for('auth', function (Request $request) {
            return Limit::perMinute(15)->by($request->ip().'|'.strtolower((string) $request->input('email')));
        });

        RateLimiter::for('api', function (Request $request) {
            return Limit::perMinute(120)->by($request->user()?->id ?: $request->ip());
        });
    }
}
