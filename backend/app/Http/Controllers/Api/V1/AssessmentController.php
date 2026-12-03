<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Assessment;
use App\Models\AssessmentAnswer;
use App\Models\AssessmentAttempt;
use App\Models\AssessmentQuestion;
use App\Models\AssessmentResult;
use App\Services\AcademicScoringService;
use App\Services\RiasecScoringService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Gate;
use Illuminate\Validation\ValidationException;

class AssessmentController extends Controller
{
    public function __construct(
        private readonly RiasecScoringService $riasecScoring,
        private readonly AcademicScoringService $academicScoring,
    ) {
    }

    public function index(Request $request): JsonResponse
    {
        $user = $request->user();
        $type = $request->query('type');

        $assessments = Assessment::query()
            ->where('is_active', true)
            ->whereNull('archived_at')
            ->when($type, fn ($q) => $q->where('type', $type))
            ->withCount(['questions' => fn ($q) => $q->where('is_active', true)])
            ->with('domains:id,assessment_id,code,name,description,sort_order')
            ->orderBy('type')
            ->orderByDesc('version')
            ->get();

        $inProgressByAssessment = AssessmentAttempt::where('user_id', $user->id)
            ->where('status', AssessmentAttempt::STATUS_IN_PROGRESS)
            ->withCount('answers')
            ->latest('started_at')
            ->get()
            ->keyBy('assessment_id');

        $latestResultByType = AssessmentResult::where('user_id', $user->id)
            ->latest('calculated_at')
            ->get()
            ->unique('assessment_type')
            ->keyBy('assessment_type');

        $data = $assessments->map(function (Assessment $a) use ($inProgressByAssessment, $latestResultByType) {
            $inProgress = $inProgressByAssessment->get($a->id);
            $latestResult = $latestResultByType->get($a->type);

            return [
                'id' => $a->id,
                'type' => $a->type,
                'code' => $a->code,
                'title' => $a->title,
                'description' => $a->description,
                'instructions' => $a->instructions,
                'version' => $a->version,
                'duration_minutes' => $a->duration_minutes,
                'questions_count' => $a->questions_count,
                'domains' => $a->domains,
                'in_progress_attempt' => $inProgress ? [
                    'id' => $inProgress->id,
                    'started_at' => $inProgress->started_at?->toIso8601String(),
                    'expires_at' => $inProgress->expires_at?->toIso8601String(),
                    'current_question_index' => $inProgress->current_question_index,
                    'answered_count' => $inProgress->answers_count,
                ] : null,
                'latest_result' => $latestResult ? [
                    'id' => $latestResult->id,
                    'attempt_id' => $latestResult->attempt_id,
                    'overall_score' => $latestResult->overall_score,
                    'riasec_code' => $latestResult->riasec_code,
                    'calculated_at' => $latestResult->calculated_at?->toIso8601String(),
                ] : null,
            ];
        });

        return response()->json([
            'success' => true,
            'data' => $data,
        ]);
    }

    public function show(Request $request, int $id): JsonResponse
    {
        $assessment = Assessment::where('is_active', true)
            ->withCount(['questions' => fn ($q) => $q->where('is_active', true)])
            ->with('domains:id,assessment_id,code,name,description,sort_order')
            ->findOrFail($id);

        $inProgress = AssessmentAttempt::where('user_id', $request->user()->id)
            ->where('assessment_id', $assessment->id)
            ->where('status', AssessmentAttempt::STATUS_IN_PROGRESS)
            ->withCount('answers')
            ->latest('started_at')
            ->first();

        return response()->json([
            'success' => true,
            'data' => [
                'id' => $assessment->id,
                'type' => $assessment->type,
                'code' => $assessment->code,
                'title' => $assessment->title,
                'description' => $assessment->description,
                'instructions' => $assessment->instructions,
                'version' => $assessment->version,
                'duration_minutes' => $assessment->duration_minutes,
                'questions_count' => $assessment->questions_count,
                'domains' => $assessment->domains,
                'in_progress_attempt' => $inProgress ? [
                    'id' => $inProgress->id,
                    'started_at' => $inProgress->started_at?->toIso8601String(),
                    'expires_at' => $inProgress->expires_at?->toIso8601String(),
                    'current_question_index' => $inProgress->current_question_index,
                    'answered_count' => $inProgress->answers_count,
                ] : null,
            ],
        ]);
    }

    public function questions(int $id): JsonResponse
    {
        $assessment = Assessment::where('is_active', true)->findOrFail($id);

        $questions = AssessmentQuestion::where('assessment_id', $assessment->id)
            ->where('is_active', true)
            ->with([
                'domain:id,code,name',
                'options:id,question_id,option_label,option_text,sort_order',
            ])
            ->orderBy('sort_order')
            ->get()
            ->map(static fn (AssessmentQuestion $q) => [
                'id' => $q->id,
                'domain' => [
                    'id' => $q->domain?->id,
                    'code' => $q->domain?->code,
                    'name' => $q->domain?->name,
                ],
                'question_text' => $q->question_text,
                'question_type' => $q->question_type,
                'sort_order' => $q->sort_order,
                // Security: Never expose is_correct, score_value, or is_reversed during test!
                'options' => $q->options->map(static fn ($opt) => [
                    'id' => $opt->id,
                    'option_label' => $opt->option_label,
                    'option_text' => $opt->option_text,
                    'sort_order' => $opt->sort_order,
                ])->values(),
            ]);

        return response()->json([
            'success' => true,
            'data' => [
                'assessment_id' => $assessment->id,
                'type' => $assessment->type,
                'version' => $assessment->version,
                'duration_minutes' => $assessment->duration_minutes,
                'questions' => $questions,
            ],
        ]);
    }

    public function startAttempt(Request $request, int $id): JsonResponse
    {
        $user = $request->user();
        $assessment = Assessment::where('is_active', true)
            ->whereNull('archived_at')
            ->findOrFail($id);

        $forceNew = $request->boolean('force_new', false);

        $existing = AssessmentAttempt::where('user_id', $user->id)
            ->where('assessment_id', $assessment->id)
            ->where('status', AssessmentAttempt::STATUS_IN_PROGRESS)
            ->latest('started_at')
            ->first();

        if ($existing) {
            $isExpired = $existing->expires_at && now()->greaterThan($existing->expires_at);
            if ($forceNew || $isExpired) {
                $existing->update(['status' => AssessmentAttempt::STATUS_ABANDONED]);
            } else {
                return response()->json([
                    'success' => true,
                    'message' => 'Melanjutkan percobaan tes yang sedang berjalan.',
                    'data' => $this->formatAttemptPayload($existing),
                ]);
            }
        }

        $attempt = AssessmentAttempt::create([
            'user_id' => $user->id,
            'assessment_id' => $assessment->id,
            'assessment_type' => $assessment->type,
            'assessment_version' => $assessment->version,
            'status' => AssessmentAttempt::STATUS_IN_PROGRESS,
            'current_question_index' => 0,
            'started_at' => now(),
            'expires_at' => $assessment->duration_minutes ? now()->addMinutes($assessment->duration_minutes) : null,
            'last_saved_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Percobaan tes berhasil dimulai.',
            'data' => $this->formatAttemptPayload($attempt),
        ], 201);
    }

    public function showAttempt(Request $request, int $id): JsonResponse
    {
        $attempt = AssessmentAttempt::findOrFail($id);
        Gate::authorize('view', $attempt);

        return response()->json([
            'success' => true,
            'data' => $this->formatAttemptPayload($attempt),
        ]);
    }

    public function saveAnswers(Request $request, int $id): JsonResponse
    {
        $attempt = AssessmentAttempt::with('assessment')->findOrFail($id);
        Gate::authorize('update', $attempt);

        if ($attempt->status !== AssessmentAttempt::STATUS_IN_PROGRESS) {
            return response()->json([
                'success' => false,
                'message' => 'Percobaan tes ini tidak lagi dalam status aktif.',
            ], 422);
        }

        if ($attempt->expires_at && now()->greaterThan($attempt->expires_at)) {
            return response()->json([
                'success' => false,
                'message' => 'Waktu pengerjaan tes telah habis. Silakan kirim jawaban yang sudah tersimpan.',
            ], 422);
        }

        $validated = $request->validate([
            'current_question_index' => ['nullable', 'integer', 'min:0'],
            'answers' => ['required', 'array', 'min:1'],
            'answers.*.question_id' => ['required', 'integer'],
            'answers.*.likert_value' => ['nullable', 'integer', 'min:1', 'max:5'],
            'answers.*.option_id' => ['nullable', 'integer'],
        ]);

        $validQuestions = AssessmentQuestion::where('assessment_id', $attempt->assessment_id)
            ->where('is_active', true)
            ->with('options:id,question_id')
            ->get()
            ->keyBy('id');

        DB::transaction(function () use ($attempt, $validated, $validQuestions): void {
            foreach ($validated['answers'] as $row) {
                $question = $validQuestions->get($row['question_id']);
                if (! $question) {
                    throw ValidationException::withMessages([
                        'answers' => ["Pertanyaan ID {$row['question_id']} tidak termasuk dalam tes ini."],
                    ]);
                }

                if ($attempt->assessment_type === Assessment::TYPE_RIASEC) {
                    $likert = $row['likert_value'] ?? null;
                    if (! $likert || $likert < 1 || $likert > 5) {
                        throw ValidationException::withMessages([
                            'answers' => ['Jawaban RIASEC wajib berupa skala Likert 1 sampai 5.'],
                        ]);
                    }

                    AssessmentAnswer::updateOrCreate(
                        ['attempt_id' => $attempt->id, 'question_id' => $question->id],
                        ['likert_value' => $likert, 'option_id' => $row['option_id'] ?? null]
                    );
                } else {
                    $optionId = $row['option_id'] ?? null;
                    if (! $optionId || ! $question->options->contains('id', $optionId)) {
                        throw ValidationException::withMessages([
                            'answers' => ["Pilihan jawaban tidak valid untuk pertanyaan ID {$question->id}."],
                        ]);
                    }

                    AssessmentAnswer::updateOrCreate(
                        ['attempt_id' => $attempt->id, 'question_id' => $question->id],
                        ['option_id' => $optionId, 'likert_value' => null]
                    );
                }
            }

            $updates = ['last_saved_at' => now()];
            if (array_key_exists('current_question_index', $validated) && $validated['current_question_index'] !== null) {
                $updates['current_question_index'] = $validated['current_question_index'];
            }
            $attempt->update($updates);
        });

        return response()->json([
            'success' => true,
            'message' => 'Jawaban berhasil disimpan.',
            'data' => [
                'attempt_id' => $attempt->id,
                'answered_count' => $attempt->answers()->count(),
                'current_question_index' => $attempt->fresh()->current_question_index,
                'last_saved_at' => $attempt->fresh()->last_saved_at?->toIso8601String(),
            ],
        ]);
    }

    public function submitAttempt(Request $request, int $id): JsonResponse
    {
        $attempt = AssessmentAttempt::findOrFail($id);
        Gate::authorize('update', $attempt);

        $result = $attempt->assessment_type === Assessment::TYPE_RIASEC
            ? $this->riasecScoring->evaluate($attempt)
            : $this->academicScoring->evaluate($attempt);

        return response()->json([
            'success' => true,
            'message' => 'Tes berhasil diselesaikan dan dinilai.',
            'data' => $this->formatResult($result),
        ]);
    }

    public function attemptResult(Request $request, int $id): JsonResponse
    {
        $attempt = AssessmentAttempt::with('result.details', 'assessment:id,title,type,version')->findOrFail($id);
        Gate::authorize('view', $attempt);

        if (! $attempt->result) {
            return response()->json([
                'success' => false,
                'message' => 'Hasil tes belum tersedia karena percobaan belum diselesaikan.',
            ], 404);
        }

        return response()->json([
            'success' => true,
            'data' => $this->formatResult($attempt->result),
        ]);
    }

    public function history(Request $request): JsonResponse
    {
        $user = $request->user();
        $type = $request->query('type');

        $results = AssessmentResult::where('user_id', $user->id)
            ->when($type, fn ($q) => $q->where('assessment_type', $type))
            ->with(['details', 'assessment:id,title,code,type,version', 'attempt:id,status,started_at,completed_at'])
            ->latest('calculated_at')
            ->get();

        // Build comparison between latest and previous attempt for each type
        $comparison = [];
        foreach ([Assessment::TYPE_RIASEC, Assessment::TYPE_ACADEMIC] as $t) {
            $typeResults = $results->where('assessment_type', $t)->values();
            if ($typeResults->count() >= 2) {
                $latest = $typeResults[0];
                $previous = $typeResults[1];
                $domainDeltas = [];
                foreach ($latest->details as $d) {
                    $prevDetail = $previous->details->firstWhere('domain_code', $d->domain_code);
                    $domainDeltas[] = [
                        'domain_code' => $d->domain_code,
                        'domain_name' => $d->domain_name,
                        'latest_score' => $d->normalized_score,
                        'previous_score' => $prevDetail?->normalized_score ?? 0.0,
                        'delta' => round($d->normalized_score - ($prevDetail?->normalized_score ?? 0.0), 2),
                    ];
                }
                $comparison[$t] = [
                    'latest_result_id' => $latest->id,
                    'previous_result_id' => $previous->id,
                    'latest_date' => $latest->calculated_at?->toIso8601String(),
                    'previous_date' => $previous->calculated_at?->toIso8601String(),
                    'overall_delta' => round($latest->overall_score - $previous->overall_score, 2),
                    'domain_deltas' => $domainDeltas,
                ];
            }
        }

        return response()->json([
            'success' => true,
            'data' => [
                'results' => $results->map(fn (AssessmentResult $r) => $this->formatResult($r))->values(),
                'comparisons' => $comparison,
            ],
        ]);
    }

    public function historyDetail(Request $request, int $id): JsonResponse
    {
        $result = AssessmentResult::where('user_id', $request->user()->id)
            ->with(['details', 'assessment:id,title,code,type,version', 'attempt:id,status,started_at,completed_at'])
            ->findOrFail($id);

        return response()->json([
            'success' => true,
            'data' => $this->formatResult($result),
        ]);
    }

    private function formatAttemptPayload(AssessmentAttempt $attempt): array
    {
        $attempt->load([
            'assessment.domains:id,assessment_id,code,name,description,sort_order',
            'answers:id,attempt_id,question_id,option_id,likert_value',
        ]);

        $questions = AssessmentQuestion::where('assessment_id', $attempt->assessment_id)
            ->where('is_active', true)
            ->with([
                'domain:id,code,name',
                'options:id,question_id,option_label,option_text,sort_order',
            ])
            ->orderBy('sort_order')
            ->get()
            ->map(static fn (AssessmentQuestion $q) => [
                'id' => $q->id,
                'domain' => [
                    'code' => $q->domain?->code,
                    'name' => $q->domain?->name,
                ],
                'question_text' => $q->question_text,
                'question_type' => $q->question_type,
                'sort_order' => $q->sort_order,
                'options' => $q->options->map(static fn ($opt) => [
                    'id' => $opt->id,
                    'option_label' => $opt->option_label,
                    'option_text' => $opt->option_text,
                    'sort_order' => $opt->sort_order,
                ])->values(),
            ]);

        $remainingSeconds = null;
        if ($attempt->expires_at) {
            $remainingSeconds = max(0, (int) now()->diffInSeconds($attempt->expires_at, false));
        }

        return [
            'id' => $attempt->id,
            'assessment_id' => $attempt->assessment_id,
            'assessment_title' => $attempt->assessment?->title,
            'assessment_type' => $attempt->assessment_type,
            'assessment_version' => $attempt->assessment_version,
            'duration_minutes' => $attempt->assessment?->duration_minutes,
            'status' => $attempt->status,
            'current_question_index' => $attempt->current_question_index,
            'started_at' => $attempt->started_at?->toIso8601String(),
            'expires_at' => $attempt->expires_at?->toIso8601String(),
            'remaining_seconds' => $remainingSeconds,
            'last_saved_at' => $attempt->last_saved_at?->toIso8601String(),
            'questions' => $questions,
            'answers' => $attempt->answers->map(static fn ($ans) => [
                'question_id' => $ans->question_id,
                'option_id' => $ans->option_id,
                'likert_value' => $ans->likert_value,
            ])->values(),
        ];
    }

    private function formatResult(AssessmentResult $result): array
    {
        $result->loadMissing(['details', 'assessment:id,title,code,type,version', 'attempt:id,status,started_at,completed_at']);

        return [
            'id' => $result->id,
            'attempt_id' => $result->attempt_id,
            'assessment_id' => $result->assessment_id,
            'assessment_title' => $result->assessment?->title,
            'assessment_type' => $result->assessment_type,
            'assessment_version' => $result->assessment_version,
            'overall_score' => $result->overall_score,
            'riasec_code' => $result->riasec_code,
            'top_domains' => $result->top_domains,
            'summary' => $result->summary,
            'interpretation' => $result->interpretation,
            'calculated_at' => $result->calculated_at?->toIso8601String(),
            'attempt_status' => $result->attempt?->status,
            'details' => $result->details->map(static fn ($d) => [
                'domain_code' => $d->domain_code,
                'domain_name' => $d->domain_name,
                'raw_score' => $d->raw_score,
                'max_score' => $d->max_score,
                'normalized_score' => $d->normalized_score,
                'rank' => $d->rank,
                'interpretation' => $d->interpretation,
            ])->values(),
        ];
    }
}
