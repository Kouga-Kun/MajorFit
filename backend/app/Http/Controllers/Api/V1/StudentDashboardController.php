<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Assessment;
use App\Models\AssessmentAttempt;
use App\Models\AssessmentResult;
use App\Models\CareerPlan;
use App\Models\RecommendationRun;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class StudentDashboardController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $user = $request->user()->load('studentProfile');

        $activeRiasec = Assessment::where('type', Assessment::TYPE_RIASEC)->where('is_active', true)->latest('version')->first();
        $activeAcademic = Assessment::where('type', Assessment::TYPE_ACADEMIC)->where('is_active', true)->latest('version')->first();

        $latestRiasecResult = AssessmentResult::where('user_id', $user->id)
            ->where('assessment_type', Assessment::TYPE_RIASEC)
            ->with('details')
            ->latest('calculated_at')
            ->first();

        $latestAcademicResult = AssessmentResult::where('user_id', $user->id)
            ->where('assessment_type', Assessment::TYPE_ACADEMIC)
            ->with('details')
            ->latest('calculated_at')
            ->first();

        $inProgressRiasec = AssessmentAttempt::where('user_id', $user->id)
            ->where('assessment_type', Assessment::TYPE_RIASEC)
            ->where('status', AssessmentAttempt::STATUS_IN_PROGRESS)
            ->latest('started_at')
            ->first();

        $inProgressAcademic = AssessmentAttempt::where('user_id', $user->id)
            ->where('assessment_type', Assessment::TYPE_ACADEMIC)
            ->where('status', AssessmentAttempt::STATUS_IN_PROGRESS)
            ->latest('started_at')
            ->first();

        $latestRecommendation = RecommendationRun::where('user_id', $user->id)
            ->with([
                'items' => fn ($q) => $q->orderBy('rank')->limit(4),
                'items.major.careers:id,slug,title,category',
            ])
            ->latest('generated_at')
            ->first();

        // Collect recommended careers from top recommended majors
        $recommendedCareers = [];
        if ($latestRecommendation) {
            $seenCareerIds = [];
            foreach ($latestRecommendation->items as $item) {
                if (! $item->major) {
                    continue;
                }
                foreach ($item->major->careers as $career) {
                    if (! in_array($career->id, $seenCareerIds, true)) {
                        $seenCareerIds[] = $career->id;
                        $recommendedCareers[] = [
                            'id' => $career->id,
                            'slug' => $career->slug,
                            'title' => $career->title,
                            'category' => $career->category,
                            'from_major' => $item->major->name,
                        ];
                    }
                    if (count($recommendedCareers) >= 4) {
                        break 2;
                    }
                }
            }
        }

        // Career planner progress
        $plans = CareerPlan::where('user_id', $user->id)->with('tasks')->get();
        $totalTasks = 0;
        $doneTasks = 0;
        $upcomingTasks = [];
        foreach ($plans as $plan) {
            foreach ($plan->tasks as $task) {
                $totalTasks++;
                if ($task->status === 'done') {
                    $doneTasks++;
                } elseif ($task->due_date) {
                    $upcomingTasks[] = [
                        'id' => $task->id,
                        'plan_id' => $plan->id,
                        'plan_title' => $plan->title,
                        'title' => $task->title,
                        'due_date' => $task->due_date->format('Y-m-d'),
                        'priority' => $task->priority,
                        'status' => $task->status,
                    ];
                }
            }
        }
        usort($upcomingTasks, static fn (array $a, array $b) => strcmp($a['due_date'], $b['due_date']));

        // Recent real activities derived from DB records
        $recentActivities = [];
        $recentAttempts = AssessmentAttempt::where('user_id', $user->id)
            ->with('assessment:id,title,type')
            ->latest('updated_at')
            ->limit(5)
            ->get();

        foreach ($recentAttempts as $att) {
            $typeLabel = $att->assessment_type === Assessment::TYPE_RIASEC ? 'Tes Minat RIASEC' : 'Tes Kemampuan Akademik';
            $statusLabel = $att->status === AssessmentAttempt::STATUS_COMPLETED ? 'Menyelesaikan' : 'Mengerjakan';
            $recentActivities[] = [
                'type' => 'assessment',
                'title' => "{$statusLabel} {$typeLabel}",
                'subtitle' => $att->assessment?->title ?? $typeLabel,
                'timestamp' => ($att->completed_at ?? $att->updated_at)?->toIso8601String(),
            ];
        }

        if ($latestRecommendation) {
            $recentActivities[] = [
                'type' => 'recommendation',
                'title' => 'Menghasilkan Rekomendasi Jurusan',
                'subtitle' => 'Versi Algoritma v'.$latestRecommendation->algorithm_version,
                'timestamp' => $latestRecommendation->generated_at?->toIso8601String(),
            ];
        }

        usort($recentActivities, static fn (array $a, array $b) => strcmp((string) $b['timestamp'], (string) $a['timestamp']));

        // Actionable notifications derived strictly from real student state
        $notifications = [];
        if (! $latestRiasecResult) {
            $notifications[] = [
                'type' => 'action',
                'title' => 'Mulai Tes Minat RIASEC',
                'message' => 'Kenali 3 dimensi minat dominan Anda untuk membuka rekomendasi jurusan personal.',
                'route' => '/student/riasec-test',
            ];
        }
        if (! $latestAcademicResult) {
            $notifications[] = [
                'type' => 'action',
                'title' => 'Mulai Tes Kemampuan Akademik',
                'message' => 'Ukur kemampuan Numerik, Verbal, Logika, dan Spasial Anda.',
                'route' => '/student/academic-test',
            ];
        }
        if ($latestRiasecResult && $latestAcademicResult && ! $latestRecommendation) {
            $notifications[] = [
                'type' => 'ready',
                'title' => 'Rekomendasi Jurusan Siap Dihitung',
                'message' => 'Kedua tes telah selesai. Buat rekomendasi jurusan MajorFit Anda sekarang.',
                'route' => '/student/recommendations',
            ];
        }
        foreach (array_slice($upcomingTasks, 0, 2) as $ut) {
            $notifications[] = [
                'type' => 'reminder',
                'title' => 'Target Career Planner: '.$ut['title'],
                'message' => "Tenggat {$ut['due_date']} pada rencana \"{$ut['plan_title']}\".",
                'route' => '/student/career-planner',
            ];
        }

        return response()->json([
            'success' => true,
            'data' => [
                'student' => [
                    'id' => $user->id,
                    'name' => $user->name,
                    'email' => $user->email,
                    'avatar_url' => $user->avatar_url,
                    'education_level' => $user->studentProfile?->education_level,
                    'grade_level' => $user->studentProfile?->grade_level,
                    'school_name' => $user->studentProfile?->school_name,
                    'major_track' => $user->studentProfile?->major_track,
                ],
                'riasec_status' => [
                    'status' => $latestRiasecResult ? 'completed' : ($inProgressRiasec ? 'in_progress' : 'not_started'),
                    'assessment_id' => $activeRiasec?->id,
                    'in_progress_attempt_id' => $inProgressRiasec?->id,
                    'latest_result' => $latestRiasecResult ? [
                        'id' => $latestRiasecResult->id,
                        'attempt_id' => $latestRiasecResult->attempt_id,
                        'riasec_code' => $latestRiasecResult->riasec_code,
                        'top_domains' => $latestRiasecResult->top_domains,
                        'summary' => $latestRiasecResult->summary,
                        'calculated_at' => $latestRiasecResult->calculated_at?->toIso8601String(),
                        'details' => $latestRiasecResult->details,
                    ] : null,
                ],
                'academic_status' => [
                    'status' => $latestAcademicResult ? 'completed' : ($inProgressAcademic ? 'in_progress' : 'not_started'),
                    'assessment_id' => $activeAcademic?->id,
                    'in_progress_attempt_id' => $inProgressAcademic?->id,
                    'latest_result' => $latestAcademicResult ? [
                        'id' => $latestAcademicResult->id,
                        'attempt_id' => $latestAcademicResult->attempt_id,
                        'overall_score' => $latestAcademicResult->overall_score,
                        'top_domains' => $latestAcademicResult->top_domains,
                        'summary' => $latestAcademicResult->summary,
                        'calculated_at' => $latestAcademicResult->calculated_at?->toIso8601String(),
                        'details' => $latestAcademicResult->details,
                    ] : null,
                ],
                'recommendations' => $latestRecommendation ? [
                    'run_id' => $latestRecommendation->id,
                    'algorithm_version' => $latestRecommendation->algorithm_version,
                    'interest_weight' => $latestRecommendation->interest_weight,
                    'academic_weight' => $latestRecommendation->academic_weight,
                    'generated_at' => $latestRecommendation->generated_at?->toIso8601String(),
                    'top_majors' => $latestRecommendation->items->map(static fn ($item) => [
                        'rank' => $item->rank,
                        'major_id' => $item->major_id,
                        'major_name' => $item->major?->name ?? ($item->major_snapshot['name'] ?? '-'),
                        'category' => $item->major?->category ?? ($item->major_snapshot['category'] ?? ''),
                        'field_of_study' => $item->major?->field_of_study ?? ($item->major_snapshot['field_of_study'] ?? ''),
                        'final_score' => $item->final_score,
                        'interest_fit_score' => $item->interest_fit_score,
                        'academic_fit_score' => $item->academic_fit_score,
                        'reason_summary' => $item->reason_summary,
                    ])->values(),
                    'recommended_careers' => $recommendedCareers,
                ] : null,
                'career_planner_summary' => [
                    'total_plans' => $plans->count(),
                    'active_plans' => $plans->where('status', 'active')->count(),
                    'total_tasks' => $totalTasks,
                    'completed_tasks' => $doneTasks,
                    'progress_percent' => $totalTasks > 0 ? round(($doneTasks / $totalTasks) * 100, 1) : 0.0,
                    'upcoming_tasks' => array_slice($upcomingTasks, 0, 4),
                ],
                'favorites_summary' => [
                    'majors' => $user->savedMajors()->count(),
                    'careers' => $user->savedCareers()->count(),
                    'scholarships' => $user->savedScholarships()->count(),
                ],
                'recent_activities' => array_slice($recentActivities, 0, 6),
                'notifications' => $notifications,
            ],
        ]);
    }
}
