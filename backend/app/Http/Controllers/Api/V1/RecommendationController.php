<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Assessment;
use App\Models\AssessmentResult;
use App\Models\RecommendationRun;
use App\Services\RecommendationService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class RecommendationController extends Controller
{
    public function __construct(private readonly RecommendationService $recommendationService)
    {
    }

    public function generate(Request $request): JsonResponse
    {
        $run = $this->recommendationService->generateForStudent($request->user());

        return response()->json([
            'success' => true,
            'message' => 'Rekomendasi jurusan MajorFit berhasil dibuat berdasarkan hasil tes terbaru Anda.',
            'data' => $this->formatRun($run, $request->user()->savedMajors()->pluck('majors.id')->all()),
        ], 201);
    }

    public function latest(Request $request): JsonResponse
    {
        $user = $request->user();

        $latestRiasec = AssessmentResult::where('user_id', $user->id)
            ->where('assessment_type', Assessment::TYPE_RIASEC)
            ->latest('calculated_at')
            ->first();

        $latestAcademic = AssessmentResult::where('user_id', $user->id)
            ->where('assessment_type', Assessment::TYPE_ACADEMIC)
            ->latest('calculated_at')
            ->first();

        $missing = [];
        if (! $latestRiasec) {
            $missing[] = 'Tes Minat RIASEC';
        }
        if (! $latestAcademic) {
            $missing[] = 'Tes Kemampuan Akademik';
        }

        $latestRun = RecommendationRun::where('user_id', $user->id)
            ->with([
                'riasecResult:id,riasec_code,overall_score,calculated_at,assessment_version',
                'academicResult:id,overall_score,calculated_at,assessment_version',
                'items.major.careers:id,slug,title,category',
            ])
            ->latest('generated_at')
            ->first();

        $savedMajorIds = $user->savedMajors()->pluck('majors.id')->all();

        $hasNewerTest = false;
        if ($latestRun && $latestRiasec && $latestAcademic) {
            $hasNewerTest = $latestRun->riasec_result_id !== $latestRiasec->id
                || $latestRun->academic_result_id !== $latestAcademic->id;
        }

        return response()->json([
            'success' => true,
            'data' => [
                'readiness' => [
                    'has_riasec' => $latestRiasec !== null,
                    'has_academic' => $latestAcademic !== null,
                    'can_generate' => empty($missing),
                    'missing_tests' => $missing,
                    'has_newer_test_results' => $hasNewerTest,
                ],
                'disclaimer' => 'Skor yang ditampilkan adalah Indeks Kecocokan MajorFit (Compatibility Index) berdasarkan keselarasan profil minat RIASEC dan kemampuan akademik, bukan probabilitas atau jaminan kelulusan.',
                'recommendation' => $latestRun ? $this->formatRun($latestRun, $savedMajorIds) : null,
            ],
        ]);
    }

    public function history(Request $request): JsonResponse
    {
        $runs = RecommendationRun::where('user_id', $request->user()->id)
            ->with(['items' => fn ($q) => $q->orderBy('rank')->limit(3), 'items.major:id,name,category'])
            ->latest('generated_at')
            ->get()
            ->map(static fn (RecommendationRun $run) => [
                'id' => $run->id,
                'algorithm_version' => $run->algorithm_version,
                'interest_weight' => $run->interest_weight,
                'academic_weight' => $run->academic_weight,
                'config_snapshot' => $run->config_snapshot,
                'generated_at' => $run->generated_at?->toIso8601String(),
                'top_majors' => $run->items->map(static fn ($item) => [
                    'rank' => $item->rank,
                    'major_id' => $item->major_id,
                    'major_name' => $item->major_snapshot['name'] ?? $item->major?->name ?? '-',
                    'final_score' => $item->final_score,
                ])->values(),
            ]);

        return response()->json([
            'success' => true,
            'data' => $runs,
        ]);
    }

    public function historyDetail(Request $request, int $id): JsonResponse
    {
        $run = RecommendationRun::where('user_id', $request->user()->id)
            ->with([
                'riasecResult:id,riasec_code,overall_score,calculated_at,assessment_version',
                'academicResult:id,overall_score,calculated_at,assessment_version',
                'items.major.careers:id,slug,title,category',
            ])
            ->findOrFail($id);

        $savedMajorIds = $request->user()->savedMajors()->pluck('majors.id')->all();

        return response()->json([
            'success' => true,
            'data' => $this->formatRun($run, $savedMajorIds),
        ]);
    }

    private function formatRun(RecommendationRun $run, array $savedMajorIds): array
    {
        // Load compact sample of up to 5 offering universities per major (fast even with 25k+ study programs)
        $majorIds = $run->items->pluck('major_id')->filter()->unique()->values()->all();
        $univsByMajor = [];
        if (! empty($majorIds)) {
            $rows = \Illuminate\Support\Facades\DB::table('study_programs')
                ->join('universities', 'universities.id', '=', 'study_programs.university_id')
                ->whereIn('study_programs.major_id', $majorIds)
                ->where('study_programs.is_active', true)
                ->where('universities.is_active', true)
                ->orderByRaw("CASE WHEN universities.type = 'PTN' THEN 1 ELSE 2 END")
                ->orderBy('universities.id')
                ->select(
                    'study_programs.major_id',
                    'study_programs.name as program_name',
                    'study_programs.degree_level',
                    'universities.id as university_id',
                    'universities.name as university_name',
                    'universities.short_name',
                    'universities.location_city',
                    'universities.type'
                )
                ->get();

            foreach ($rows as $row) {
                $mid = (int) $row->major_id;
                if (! isset($univsByMajor[$mid])) {
                    $univsByMajor[$mid] = [];
                }
                if (count($univsByMajor[$mid]) >= 5) {
                    continue;
                }
                $already = false;
                foreach ($univsByMajor[$mid] as $existing) {
                    if ($existing['id'] === (int) $row->university_id) {
                        $already = true;
                        break;
                    }
                }
                if (! $already) {
                    $univsByMajor[$mid][] = [
                        'id' => (int) $row->university_id,
                        'name' => $row->university_name,
                        'short_name' => $row->short_name,
                        'city' => $row->location_city,
                        'type' => $row->type,
                        'program_name' => $row->program_name,
                        'degree_level' => $row->degree_level,
                    ];
                }
            }
        }

        return [
            'id' => $run->id,
            'algorithm_version' => $run->algorithm_version,
            'interest_weight' => $run->interest_weight,
            'academic_weight' => $run->academic_weight,
            'config_snapshot' => $run->config_snapshot,
            'generated_at' => $run->generated_at?->toIso8601String(),
            'riasec_result' => $run->riasecResult ? [
                'id' => $run->riasecResult->id,
                'riasec_code' => $run->riasecResult->riasec_code,
                'assessment_version' => $run->riasecResult->assessment_version,
                'calculated_at' => $run->riasecResult->calculated_at?->toIso8601String(),
            ] : null,
            'academic_result' => $run->academicResult ? [
                'id' => $run->academicResult->id,
                'overall_score' => $run->academicResult->overall_score,
                'assessment_version' => $run->academicResult->assessment_version,
                'calculated_at' => $run->academicResult->calculated_at?->toIso8601String(),
            ] : null,
            'items' => $run->items->map(static function ($item) use ($savedMajorIds, $univsByMajor) {
                $major = $item->major;
                $universities = $univsByMajor[(int) $item->major_id] ?? [];

                return [
                    'id' => $item->id,
                    'rank' => $item->rank,
                    'major_id' => $item->major_id,
                    'major_name' => $item->major_snapshot['name'] ?? $major?->name ?? '-',
                    'category' => $item->major_snapshot['category'] ?? $major?->category ?? '',
                    'field_of_study' => $item->major_snapshot['field_of_study'] ?? $major?->field_of_study ?? '',
                    'degree_level' => $item->major_snapshot['degree_level'] ?? $major?->degree_level ?? 'S1',
                    'short_description' => $item->major_snapshot['short_description'] ?? $major?->short_description,
                    'interest_fit_score' => $item->interest_fit_score,
                    'academic_fit_score' => $item->academic_fit_score,
                    'final_score' => $item->final_score,
                    'score_label' => 'Indeks Kecocokan MajorFit',
                    'reason_summary' => $item->reason_summary,
                    'supporting_strengths' => $item->supporting_strengths ?? [],
                    'improvement_areas' => $item->improvement_areas ?? [],
                    'is_favorited' => in_array($item->major_id, $savedMajorIds, true),
                    'careers' => $major?->careers?->map(static fn ($c) => [
                        'id' => $c->id,
                        'slug' => $c->slug,
                        'title' => $c->title,
                        'category' => $c->category,
                    ])->values() ?? [],
                    'universities' => $universities,
                ];
            })->values(),
        ];
    }
}
