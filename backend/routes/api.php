<?php

use App\Http\Controllers\Api\V1\Admin\AdminAssessmentController;
use App\Http\Controllers\Api\V1\Admin\AdminCareerController;
use App\Http\Controllers\Api\V1\Admin\AdminDashboardController;
use App\Http\Controllers\Api\V1\Admin\AdminMajorController;
use App\Http\Controllers\Api\V1\Admin\AdminQuestionController;
use App\Http\Controllers\Api\V1\Admin\AdminRecommendationConfigController;
use App\Http\Controllers\Api\V1\Admin\AdminScholarshipController;
use App\Http\Controllers\Api\V1\Admin\AdminSettingsController;
use App\Http\Controllers\Api\V1\Admin\AdminStudentController;
use App\Http\Controllers\Api\V1\Admin\AdminUniversityController;
use App\Http\Controllers\Api\V1\AssessmentController;
use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\CareerPlannerController;
use App\Http\Controllers\Api\V1\CatalogController;
use App\Http\Controllers\Api\V1\FavoriteController;
use App\Http\Controllers\Api\V1\ProfileController;
use App\Http\Controllers\Api\V1\RecommendationController;
use App\Http\Controllers\Api\V1\StudentDashboardController;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->group(function () {
    // Public Authentication Endpoints (Rate Limited)
    Route::prefix('auth')->middleware('throttle:auth')->group(function () {
        Route::post('/register', [AuthController::class, 'register']);
        Route::post('/login', [AuthController::class, 'login']);
        Route::post('/forgot-password', [AuthController::class, 'forgotPassword']);
        Route::post('/reset-password', [AuthController::class, 'resetPassword']);
    });

    // Authenticated Endpoints (Student & Admin)
    Route::middleware(['auth:sanctum', 'active', 'throttle:api'])->group(function () {
        Route::post('/auth/logout', [AuthController::class, 'logout']);
        Route::get('/auth/me', [AuthController::class, 'me']);

        // Shared Profile Management
        Route::get('/profile', [ProfileController::class, 'show']);
        Route::put('/profile', [ProfileController::class, 'update']);
        Route::post('/profile/avatar', [ProfileController::class, 'uploadAvatar']);
        Route::put('/profile/password', [ProfileController::class, 'changePassword']);

        // Read-only Catalogs (accessible to authenticated students & admins)
        Route::get('/majors', [CatalogController::class, 'majors']);
        Route::get('/majors/{id}', [CatalogController::class, 'majorDetail']);
        Route::get('/careers', [CatalogController::class, 'careers']);
        Route::get('/careers/{id}', [CatalogController::class, 'careerDetail']);
        Route::get('/universities', [CatalogController::class, 'universities']);
        Route::get('/universities/{id}', [CatalogController::class, 'universityDetail']);
        Route::get('/universities/{id}/programs', [CatalogController::class, 'universityPrograms']);
        Route::get('/scholarships', [CatalogController::class, 'scholarships']);
        Route::get('/scholarships/{id}', [CatalogController::class, 'scholarshipDetail']);

        // Student-Exclusive Endpoints (Strict role:student RBAC)
        Route::middleware('role:student')->group(function () {
            Route::get('/student/dashboard', [StudentDashboardController::class, 'index']);

            // Assessments & Attempts
            Route::get('/assessments', [AssessmentController::class, 'index']);
            Route::get('/assessments/{id}', [AssessmentController::class, 'show']);
            Route::get('/assessments/{id}/questions', [AssessmentController::class, 'questions']);
            Route::post('/assessments/{id}/attempts', [AssessmentController::class, 'startAttempt']);
            Route::get('/attempts/{id}', [AssessmentController::class, 'showAttempt']);
            Route::put('/attempts/{id}/answers', [AssessmentController::class, 'saveAnswers']);
            Route::post('/attempts/{id}/submit', [AssessmentController::class, 'submitAttempt']);
            Route::get('/attempts/{id}/result', [AssessmentController::class, 'attemptResult']);
            Route::get('/assessment-history', [AssessmentController::class, 'history']);
            Route::get('/assessment-history/{id}', [AssessmentController::class, 'historyDetail']);

            // Recommendations
            Route::post('/recommendations/generate', [RecommendationController::class, 'generate']);
            Route::get('/recommendations/latest', [RecommendationController::class, 'latest']);
            Route::get('/recommendations/history', [RecommendationController::class, 'history']);
            Route::get('/recommendations/history/{id}', [RecommendationController::class, 'historyDetail']);

            // Favorites
            Route::get('/favorites', [FavoriteController::class, 'index']);
            Route::get('/favorites/majors', [FavoriteController::class, 'majors']);
            Route::post('/favorites/majors', [FavoriteController::class, 'saveMajor']);
            Route::delete('/favorites/majors/{majorId}', [FavoriteController::class, 'removeMajor']);
            Route::get('/favorites/careers', [FavoriteController::class, 'careers']);
            Route::post('/favorites/careers', [FavoriteController::class, 'saveCareer']);
            Route::delete('/favorites/careers/{careerId}', [FavoriteController::class, 'removeCareer']);
            Route::get('/favorites/scholarships', [FavoriteController::class, 'scholarships']);
            Route::post('/favorites/scholarships', [FavoriteController::class, 'saveScholarship']);
            Route::delete('/favorites/scholarships/{scholarshipId}', [FavoriteController::class, 'removeScholarship']);

            // Career Planner
            Route::get('/career-plans', [CareerPlannerController::class, 'index']);
            Route::post('/career-plans', [CareerPlannerController::class, 'store']);
            Route::put('/career-plans/{careerPlan}', [CareerPlannerController::class, 'update']);
            Route::delete('/career-plans/{careerPlan}', [CareerPlannerController::class, 'destroy']);
            Route::post('/career-plans/{careerPlan}/tasks', [CareerPlannerController::class, 'storeTask']);
            Route::put('/career-plan-tasks/{task}', [CareerPlannerController::class, 'updateTask']);
            Route::delete('/career-plan-tasks/{task}', [CareerPlannerController::class, 'destroyTask']);
        });

        // Admin-Exclusive Endpoints (Strict role:admin RBAC)
        Route::prefix('admin')->middleware('role:admin')->group(function () {
            Route::get('/dashboard', [AdminDashboardController::class, 'dashboard']);
            Route::get('/analytics', [AdminDashboardController::class, 'analytics']);
            Route::get('/audit-logs', [AdminDashboardController::class, 'auditLogs']);

            // Student Management
            Route::get('/students', [AdminStudentController::class, 'index']);
            Route::get('/students/{id}', [AdminStudentController::class, 'show']);
            Route::patch('/students/{id}/status', [AdminStudentController::class, 'updateStatus']);

            // Assessments (RIASEC & Academic) & Domains
            Route::get('/assessments', [AdminAssessmentController::class, 'index']);
            Route::post('/assessments', [AdminAssessmentController::class, 'store']);
            Route::get('/assessments/{id}', [AdminAssessmentController::class, 'show']);
            Route::put('/assessments/{id}', [AdminAssessmentController::class, 'update']);
            Route::post('/assessments/{id}/archive', [AdminAssessmentController::class, 'archive']);
            Route::post('/assessments/{id}/new-version', [AdminAssessmentController::class, 'newVersion']);
            Route::post('/assessments/{id}/domains', [AdminAssessmentController::class, 'storeDomain']);
            Route::put('/domains/{id}', [AdminAssessmentController::class, 'updateDomain']);

            // Questions Management
            Route::get('/questions', [AdminQuestionController::class, 'index']);
            Route::post('/questions', [AdminQuestionController::class, 'store']);
            Route::put('/questions/{id}', [AdminQuestionController::class, 'update']);
            Route::delete('/questions/{id}', [AdminQuestionController::class, 'destroy']);

            // Majors & Profiles
            Route::get('/majors', [AdminMajorController::class, 'index']);
            Route::post('/majors', [AdminMajorController::class, 'store']);
            Route::put('/majors/{id}', [AdminMajorController::class, 'update']);
            Route::put('/majors/{id}/profiles', [AdminMajorController::class, 'updateProfiles']);
            Route::delete('/majors/{id}', [AdminMajorController::class, 'destroy']);

            // Careers
            Route::get('/careers', [AdminCareerController::class, 'index']);
            Route::post('/careers', [AdminCareerController::class, 'store']);
            Route::put('/careers/{id}', [AdminCareerController::class, 'update']);
            Route::delete('/careers/{id}', [AdminCareerController::class, 'destroy']);

            // Universities & Study Programs
            Route::get('/universities', [AdminUniversityController::class, 'index']);
            Route::post('/universities', [AdminUniversityController::class, 'store']);
            Route::put('/universities/{id}', [AdminUniversityController::class, 'update']);
            Route::delete('/universities/{id}', [AdminUniversityController::class, 'destroy']);
            Route::post('/universities/{id}/programs', [AdminUniversityController::class, 'storeProgram']);
            Route::put('/study-programs/{id}', [AdminUniversityController::class, 'updateProgram']);
            Route::delete('/study-programs/{id}', [AdminUniversityController::class, 'destroyProgram']);

            // Scholarships
            Route::get('/scholarships', [AdminScholarshipController::class, 'index']);
            Route::post('/scholarships', [AdminScholarshipController::class, 'store']);
            Route::put('/scholarships/{id}', [AdminScholarshipController::class, 'update']);
            Route::delete('/scholarships/{id}', [AdminScholarshipController::class, 'destroy']);

            // Recommendation Algorithm Config & Major Profiles Matrix
            Route::get('/recommendation-config', [AdminRecommendationConfigController::class, 'index']);
            Route::put('/recommendation-config', [AdminRecommendationConfigController::class, 'update']);
            Route::get('/major-profiles', [AdminRecommendationConfigController::class, 'majorProfiles']);

            // Settings & Admin Accounts
            Route::get('/settings', [AdminSettingsController::class, 'index']);
            Route::put('/settings', [AdminSettingsController::class, 'update']);
            Route::post('/admins', [AdminSettingsController::class, 'storeAdmin']);
            Route::patch('/admins/{id}/status', [AdminSettingsController::class, 'updateAdminStatus']);
        });
    });
});
