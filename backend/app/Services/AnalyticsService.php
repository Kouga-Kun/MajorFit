<?php

namespace App\Services;

use App\Models\AdminAuditLog;
use App\Models\Assessment;
use App\Models\AssessmentAttempt;
use App\Models\AssessmentResult;
use App\Models\AssessmentResultDetail;
use App\Models\RecommendationItem;
use App\Models\RecommendationRun;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Support\Facades\DB;

class AnalyticsService
{
    public function getDashboardStats(string $period = '30d'): array
    {
        $since = $this->resolvePeriodStart($period);

        $totalStudents = User::where('role', User::ROLE_STUDENT)->count();
        $activeStudents = User::where('role', User::ROLE_STUDENT)
            ->where('status', User::STATUS_ACTIVE)
            ->count();

        $attemptsQuery = AssessmentAttempt::query();
        if ($since) {
            $attemptsQuery->where('created_at', '>=', $since);
        }

        $riasecAttempts = (clone $attemptsQuery)->where('assessment_type', Assessment::TYPE_RIASEC)->count();
        $academicAttempts = (clone $attemptsQuery)->where('assessment_type', Assessment::TYPE_ACADEMIC)->count();
        $totalAttempts = $riasecAttempts + $academicAttempts;
        $completedAttempts = (clone $attemptsQuery)->where('status', AssessmentAttempt::STATUS_COMPLETED)->count();
        $completionRate = $totalAttempts > 0 ? round(($completedAttempts / $totalAttempts) * 100, 1) : 0.0;

        $recRunsQuery = RecommendationRun::query();
        if ($since) {
            $recRunsQuery->where('generated_at', '>=', $since);
        }
        $totalRecommendations = $recRunsQuery->count();

        $riasecDistribution = $this->getRiasecDistribution($since);
        $academicAverages = $this->getAcademicDomainAverages($since);
        $topRecommendedMajors = $this->getTopRecommendedMajors($since, 6);
        $topFavoritedMajors = $this->getTopFavoritedMajors(6);
        $activityTrend = $this->getActivityTrend($period);

        $recentAdminActivities = AdminAuditLog::query()
            ->latest('created_at')
            ->limit(8)
            ->get()
            ->map(static fn (AdminAuditLog $log) => [
                'id' => $log->id,
                'actor_name' => $log->actor_name,
                'action' => $log->action,
                'entity_type' => $log->entity_type,
                'description' => $log->description,
                'created_at' => $log->created_at?->toIso8601String(),
            ])
            ->values();

        return [
            'period' => $period,
            'kpis' => [
                'total_students' => $totalStudents,
                'active_students' => $activeStudents,
                'riasec_attempts' => $riasecAttempts,
                'academic_attempts' => $academicAttempts,
                'total_attempts' => $totalAttempts,
                'completed_attempts' => $completedAttempts,
                'completion_rate' => $completionRate,
                'total_recommendations' => $totalRecommendations,
            ],
            'riasec_distribution' => $riasecDistribution,
            'academic_averages' => $academicAverages,
            'top_recommended_majors' => $topRecommendedMajors,
            'top_favorited_majors' => $topFavoritedMajors,
            'activity_trend' => $activityTrend,
            'recent_admin_activities' => $recentAdminActivities,
        ];
    }

    public function getComprehensiveReport(string $period = '30d'): array
    {
        $base = $this->getDashboardStats($period);
        $since = $this->resolvePeriodStart($period);

        $studentsByGrade = DB::table('student_profiles')
            ->select('grade_level', DB::raw('COUNT(*) as total'))
            ->groupBy('grade_level')
            ->orderBy('grade_level')
            ->get();

        $studentsByLevel = DB::table('student_profiles')
            ->select('education_level', DB::raw('COUNT(*) as total'))
            ->groupBy('education_level')
            ->get();

        $topFavoritedCareers = DB::table('saved_careers')
            ->join('careers', 'careers.id', '=', 'saved_careers.career_id')
            ->select('careers.id', 'careers.title', 'careers.category', DB::raw('COUNT(saved_careers.id) as total_saved'))
            ->groupBy('careers.id', 'careers.title', 'careers.category')
            ->orderByDesc('total_saved')
            ->limit(8)
            ->get();

        $topFavoritedScholarships = DB::table('saved_scholarships')
            ->join('scholarships', 'scholarships.id', '=', 'saved_scholarships.scholarship_id')
            ->select('scholarships.id', 'scholarships.name', 'scholarships.provider', DB::raw('COUNT(saved_scholarships.id) as total_saved'))
            ->groupBy('scholarships.id', 'scholarships.name', 'scholarships.provider')
            ->orderByDesc('total_saved')
            ->limit(8)
            ->get();

        $riasecCompleted = AssessmentAttempt::where('assessment_type', Assessment::TYPE_RIASEC)
            ->where('status', AssessmentAttempt::STATUS_COMPLETED)
            ->when($since, fn ($q) => $q->where('created_at', '>=', $since))
            ->count();

        $academicCompleted = AssessmentAttempt::where('assessment_type', Assessment::TYPE_ACADEMIC)
            ->where('status', AssessmentAttempt::STATUS_COMPLETED)
            ->when($since, fn ($q) => $q->where('created_at', '>=', $since))
            ->count();

        return array_merge($base, [
            'students_by_grade' => $studentsByGrade,
            'students_by_level' => $studentsByLevel,
            'test_completion_breakdown' => [
                'riasec_total' => $base['kpis']['riasec_attempts'],
                'riasec_completed' => $riasecCompleted,
                'academic_total' => $base['kpis']['academic_attempts'],
                'academic_completed' => $academicCompleted,
            ],
            'top_favorited_careers' => $topFavoritedCareers,
            'top_favorited_scholarships' => $topFavoritedScholarships,
        ]);
    }

    private function resolvePeriodStart(string $period): ?Carbon
    {
        return match ($period) {
            '7d' => now()->subDays(7)->startOfDay(),
            '30d' => now()->subDays(30)->startOfDay(),
            '90d' => now()->subDays(90)->startOfDay(),
            default => null,
        };
    }

    private function getRiasecDistribution(?Carbon $since): array
    {
        $codes = ['R', 'I', 'A', 'S', 'E', 'C'];
        $labels = [
            'R' => 'Realistic',
            'I' => 'Investigative',
            'A' => 'Artistic',
            'S' => 'Social',
            'E' => 'Enterprising',
            'C' => 'Conventional',
        ];

        $results = AssessmentResult::where('assessment_type', Assessment::TYPE_RIASEC)
            ->when($since, fn ($q) => $q->where('calculated_at', '>=', $since))
            ->get(['id', 'riasec_code']);

        $dominantCounts = array_fill_keys($codes, 0);
        foreach ($results as $res) {
            $firstChar = strtoupper(substr((string) $res->riasec_code, 0, 1));
            if (isset($dominantCounts[$firstChar])) {
                $dominantCounts[$firstChar]++;
            }
        }

        $avgScores = AssessmentResultDetail::query()
            ->join('assessment_results', 'assessment_results.id', '=', 'assessment_result_details.result_id')
            ->where('assessment_results.assessment_type', Assessment::TYPE_RIASEC)
            ->when($since, fn ($q) => $q->where('assessment_results.calculated_at', '>=', $since))
            ->select('assessment_result_details.domain_code', DB::raw('AVG(assessment_result_details.normalized_score) as avg_score'))
            ->groupBy('assessment_result_details.domain_code')
            ->pluck('avg_score', 'domain_code');

        return array_map(static fn (string $code) => [
            'code' => $code,
            'name' => $labels[$code],
            'dominant_count' => $dominantCounts[$code],
            'average_score' => round((float) ($avgScores[$code] ?? 0.0), 1),
        ], $codes);
    }

    private function getAcademicDomainAverages(?Carbon $since): array
    {
        $codes = ['NUM' => 'Numerik', 'VER' => 'Verbal', 'LOG' => 'Logika', 'SPA' => 'Spasial'];

        $avgRows = AssessmentResultDetail::query()
            ->join('assessment_results', 'assessment_results.id', '=', 'assessment_result_details.result_id')
            ->where('assessment_results.assessment_type', Assessment::TYPE_ACADEMIC)
            ->when($since, fn ($q) => $q->where('assessment_results.calculated_at', '>=', $since))
            ->select(
                'assessment_result_details.domain_code',
                DB::raw('AVG(assessment_result_details.normalized_score) as avg_score'),
                DB::raw('COUNT(*) as sample_count')
            )
            ->groupBy('assessment_result_details.domain_code')
            ->get()
            ->keyBy('domain_code');

        $output = [];
        foreach ($codes as $code => $name) {
            $row = $avgRows->get($code);
            $output[] = [
                'code' => $code,
                'name' => $name,
                'average_score' => round((float) ($row->avg_score ?? 0.0), 1),
                'sample_count' => (int) ($row->sample_count ?? 0),
            ];
        }

        return $output;
    }

    private function getTopRecommendedMajors(?Carbon $since, int $limit): array
    {
        return RecommendationItem::query()
            ->join('recommendation_runs', 'recommendation_runs.id', '=', 'recommendation_items.recommendation_run_id')
            ->join('majors', 'majors.id', '=', 'recommendation_items.major_id')
            ->where('recommendation_items.rank', '<=', 3)
            ->when($since, fn ($q) => $q->where('recommendation_runs.generated_at', '>=', $since))
            ->select(
                'majors.id',
                'majors.name',
                'majors.category',
                'majors.field_of_study',
                DB::raw('COUNT(recommendation_items.id) as recommendation_count'),
                DB::raw('AVG(recommendation_items.final_score) as avg_fit_score')
            )
            ->groupBy('majors.id', 'majors.name', 'majors.category', 'majors.field_of_study')
            ->orderByDesc('recommendation_count')
            ->orderByDesc('avg_fit_score')
            ->limit($limit)
            ->get()
            ->map(static fn ($row) => [
                'id' => (int) $row->id,
                'name' => $row->name,
                'category' => $row->category,
                'field_of_study' => $row->field_of_study,
                'recommendation_count' => (int) $row->recommendation_count,
                'avg_fit_score' => round((float) $row->avg_fit_score, 1),
            ])
            ->values()
            ->all();
    }

    private function getTopFavoritedMajors(int $limit): array
    {
        return DB::table('saved_majors')
            ->join('majors', 'majors.id', '=', 'saved_majors.major_id')
            ->select('majors.id', 'majors.name', 'majors.category', DB::raw('COUNT(saved_majors.id) as total_saved'))
            ->groupBy('majors.id', 'majors.name', 'majors.category')
            ->orderByDesc('total_saved')
            ->limit($limit)
            ->get()
            ->map(static fn ($row) => [
                'id' => (int) $row->id,
                'name' => $row->name,
                'category' => $row->category,
                'total_saved' => (int) $row->total_saved,
            ])
            ->values()
            ->all();
    }

    private function getActivityTrend(string $period): array
    {
        $days = match ($period) {
            '7d' => 7,
            '90d' => 14,
            default => 10,
        };

        $startDate = now()->subDays($days - 1)->startOfDay();

        $users = User::where('role', User::ROLE_STUDENT)
            ->where('created_at', '>=', $startDate)
            ->get(['created_at']);

        $attempts = AssessmentAttempt::where('created_at', '>=', $startDate)
            ->get(['created_at']);

        $recommendations = RecommendationRun::where('generated_at', '>=', $startDate)
            ->get(['generated_at']);

        $buckets = [];
        for ($i = $days - 1; $i >= 0; $i--) {
            $date = now()->subDays($i)->format('Y-m-d');
            $buckets[$date] = [
                'date' => $date,
                'label' => now()->subDays($i)->format('d M'),
                'new_students' => 0,
                'test_attempts' => 0,
                'recommendations' => 0,
            ];
        }

        foreach ($users as $u) {
            $d = $u->created_at?->format('Y-m-d');
            if ($d && isset($buckets[$d])) {
                $buckets[$d]['new_students']++;
            }
        }

        foreach ($attempts as $a) {
            $d = $a->created_at?->format('Y-m-d');
            if ($d && isset($buckets[$d])) {
                $buckets[$d]['test_attempts']++;
            }
        }

        foreach ($recommendations as $r) {
            $d = $r->generated_at?->format('Y-m-d');
            if ($d && isset($buckets[$d])) {
                $buckets[$d]['recommendations']++;
            }
        }

        return array_values($buckets);
    }
}
