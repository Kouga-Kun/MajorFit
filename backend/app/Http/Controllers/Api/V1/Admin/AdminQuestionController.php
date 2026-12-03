<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\Assessment;
use App\Models\AssessmentDomain;
use App\Models\AssessmentOption;
use App\Models\AssessmentQuestion;
use App\Services\AuditLogService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class AdminQuestionController extends Controller
{
    public function __construct(private readonly AuditLogService $auditLog)
    {
    }

    public function index(Request $request): JsonResponse
    {
        $assessmentId = $request->query('assessment_id');
        $type = $request->query('type');
        $domainId = $request->query('domain_id');
        $search = trim((string) $request->query('search', ''));
        $perPage = min(50, max(10, (int) $request->query('per_page', 20)));

        $paginated = AssessmentQuestion::query()
            ->with(['assessment:id,title,type,version', 'domain:id,code,name', 'options'])
            ->when($assessmentId, fn ($q) => $q->where('assessment_id', $assessmentId))
            ->when($type, fn ($q) => $q->whereHas('assessment', fn ($a) => $a->where('type', $type)))
            ->when($domainId, fn ($q) => $q->where('domain_id', $domainId))
            ->when($search !== '', fn ($q) => $q->where('question_text', 'like', "%{$search}%"))
            ->orderBy('assessment_id')
            ->orderBy('sort_order')
            ->paginate($perPage);

        $items = collect($paginated->items())->map(function (AssessmentQuestion $q) {
            $q->options->each->makeVisible(['is_correct', 'score_value']);
            return $q;
        });

        return response()->json([
            'success' => true,
            'data' => $items,
            'meta' => [
                'current_page' => $paginated->currentPage(),
                'last_page' => $paginated->lastPage(),
                'per_page' => $paginated->perPage(),
                'total' => $paginated->total(),
            ],
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'assessment_id' => ['required', 'integer', 'exists:assessments,id'],
            'domain_id' => ['required', 'integer', 'exists:assessment_domains,id'],
            'question_text' => ['required', 'string', 'min:5'],
            'is_reversed' => ['boolean'],
            'weight' => ['nullable', 'numeric', 'min:0.1', 'max:20'],
            'sort_order' => ['nullable', 'integer', 'min:1'],
            'is_active' => ['boolean'],
            'options' => ['nullable', 'array'],
            'options.*.option_label' => ['required_with:options', 'string', 'max:20'],
            'options.*.option_text' => ['required_with:options', 'string'],
            'options.*.score_value' => ['nullable', 'integer'],
            'options.*.is_correct' => ['nullable', 'boolean'],
        ]);

        $assessment = Assessment::findOrFail($validated['assessment_id']);
        $domain = AssessmentDomain::where('assessment_id', $assessment->id)->findOrFail($validated['domain_id']);

        if ($assessment->type === Assessment::TYPE_ACADEMIC) {
            $options = $validated['options'] ?? [];
            if (count($options) < 2) {
                throw ValidationException::withMessages([
                    'options' => ['Soal tes akademik wajib memiliki minimal 2 pilihan jawaban.'],
                ]);
            }
            $correctCount = collect($options)->filter(fn ($o) => ! empty($o['is_correct']))->count();
            if ($correctCount !== 1) {
                throw ValidationException::withMessages([
                    'options' => ['Soal tes akademik wajib memiliki tepat 1 pilihan jawaban benar.'],
                ]);
            }
        }

        $question = DB::transaction(function () use ($assessment, $domain, $validated): AssessmentQuestion {
            $maxOrder = (int) AssessmentQuestion::where('assessment_id', $assessment->id)->max('sort_order');

            $created = AssessmentQuestion::create([
                'assessment_id' => $assessment->id,
                'domain_id' => $domain->id,
                'question_text' => $validated['question_text'],
                'question_type' => $assessment->type === Assessment::TYPE_RIASEC
                    ? AssessmentQuestion::TYPE_LIKERT
                    : AssessmentQuestion::TYPE_MULTIPLE_CHOICE,
                'is_reversed' => $assessment->type === Assessment::TYPE_RIASEC
                    ? (bool) ($validated['is_reversed'] ?? false)
                    : false,
                'weight' => $validated['weight'] ?? 1.00,
                'sort_order' => $validated['sort_order'] ?? ($maxOrder + 1),
                'is_active' => $validated['is_active'] ?? true,
            ]);

            if ($assessment->type === Assessment::TYPE_RIASEC && empty($validated['options'])) {
                $likertLabels = [
                    1 => 'Sangat Tidak Sesuai',
                    2 => 'Tidak Sesuai',
                    3 => 'Netral',
                    4 => 'Sesuai',
                    5 => 'Sangat Sesuai',
                ];
                foreach ($likertLabels as $val => $label) {
                    AssessmentOption::create([
                        'question_id' => $created->id,
                        'option_label' => (string) $val,
                        'option_text' => $label,
                        'score_value' => $val,
                        'is_correct' => false,
                        'sort_order' => $val,
                    ]);
                }
            } else {
                foreach ($validated['options'] ?? [] as $idx => $opt) {
                    $isCorrect = (bool) ($opt['is_correct'] ?? false);
                    AssessmentOption::create([
                        'question_id' => $created->id,
                        'option_label' => $opt['option_label'],
                        'option_text' => $opt['option_text'],
                        'score_value' => $opt['score_value'] ?? ($isCorrect ? 1 : 0),
                        'is_correct' => $isCorrect,
                        'sort_order' => $idx + 1,
                    ]);
                }
            }

            return $created->load(['assessment:id,title,type,version', 'domain:id,code,name', 'options']);
        });

        $question->options->each->makeVisible(['is_correct', 'score_value']);

        $this->auditLog->log(
            $request->user(),
            'question.created',
            'AssessmentQuestion',
            $question->id,
            "Menambahkan pertanyaan baru pada tes {$assessment->title} domain {$domain->code}.",
            null,
            ['question_text' => $question->question_text, 'domain_code' => $domain->code],
            $request
        );

        return response()->json([
            'success' => true,
            'message' => 'Pertanyaan berhasil ditambahkan.',
            'data' => $question,
        ], 201);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        $question = AssessmentQuestion::with(['assessment', 'options'])->findOrFail($id);

        $validated = $request->validate([
            'domain_id' => ['sometimes', 'integer', 'exists:assessment_domains,id'],
            'question_text' => ['sometimes', 'required', 'string', 'min:5'],
            'is_reversed' => ['sometimes', 'boolean'],
            'weight' => ['sometimes', 'numeric', 'min:0.1', 'max:20'],
            'sort_order' => ['sometimes', 'integer', 'min:1'],
            'is_active' => ['sometimes', 'boolean'],
            'options' => ['sometimes', 'array', 'min:2'],
            'options.*.option_label' => ['required_with:options', 'string', 'max:20'],
            'options.*.option_text' => ['required_with:options', 'string'],
            'options.*.score_value' => ['nullable', 'integer'],
            'options.*.is_correct' => ['nullable', 'boolean'],
        ]);

        if (isset($validated['options']) && $question->assessment->type === Assessment::TYPE_ACADEMIC) {
            $correctCount = collect($validated['options'])->filter(fn ($o) => ! empty($o['is_correct']))->count();
            if ($correctCount !== 1) {
                throw ValidationException::withMessages([
                    'options' => ['Soal tes akademik wajib memiliki tepat 1 pilihan jawaban benar.'],
                ]);
            }
        }

        $oldValues = $question->only(['domain_id', 'question_text', 'is_reversed', 'weight', 'sort_order', 'is_active']);

        DB::transaction(function () use ($question, $validated): void {
            $question->update(collect($validated)->except('options')->all());

            if (isset($validated['options'])) {
                $question->options()->delete();
                foreach ($validated['options'] as $idx => $opt) {
                    $isCorrect = (bool) ($opt['is_correct'] ?? false);
                    AssessmentOption::create([
                        'question_id' => $question->id,
                        'option_label' => $opt['option_label'],
                        'option_text' => $opt['option_text'],
                        'score_value' => $opt['score_value'] ?? ($isCorrect ? 1 : 0),
                        'is_correct' => $isCorrect,
                        'sort_order' => $idx + 1,
                    ]);
                }
            }
        });

        $question->refresh()->load(['assessment:id,title,type,version', 'domain:id,code,name', 'options']);
        $question->options->each->makeVisible(['is_correct', 'score_value']);

        $this->auditLog->log(
            $request->user(),
            'question.updated',
            'AssessmentQuestion',
            $question->id,
            "Memperbarui pertanyaan #{$question->id} pada tes {$question->assessment->title}.",
            $oldValues,
            $question->only(['domain_id', 'question_text', 'is_reversed', 'weight', 'sort_order', 'is_active']),
            $request
        );

        return response()->json([
            'success' => true,
            'message' => 'Pertanyaan berhasil diperbarui.',
            'data' => $question,
        ]);
    }

    public function destroy(Request $request, int $id): JsonResponse
    {
        $question = AssessmentQuestion::with('assessment')->findOrFail($id);
        $question->update(['is_active' => false]);
        $question->delete();

        $this->auditLog->log(
            $request->user(),
            'question.archived',
            'AssessmentQuestion',
            $question->id,
            "Mengarsipkan pertanyaan #{$question->id} pada tes {$question->assessment?->title}.",
            ['question_text' => $question->question_text],
            ['is_active' => false],
            $request
        );

        return response()->json([
            'success' => true,
            'message' => 'Pertanyaan berhasil diarsipkan.',
        ]);
    }
}
