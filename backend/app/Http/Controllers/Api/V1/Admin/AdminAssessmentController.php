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
use Illuminate\Validation\Rule;

class AdminAssessmentController extends Controller
{
    public function __construct(private readonly AuditLogService $auditLog)
    {
    }

    public function index(Request $request): JsonResponse
    {
        $type = $request->query('type');
        $includeArchived = $request->boolean('include_archived', true);

        $assessments = Assessment::query()
            ->when($type, fn ($q) => $q->where('type', $type))
            ->when(! $includeArchived, fn ($q) => $q->whereNull('archived_at'))
            ->with(['domains' => fn ($q) => $q->orderBy('sort_order')])
            ->withCount(['questions', 'attempts', 'results'])
            ->orderBy('type')
            ->orderByDesc('version')
            ->get();

        return response()->json([
            'success' => true,
            'data' => $assessments,
        ]);
    }

    public function show(int $id): JsonResponse
    {
        $assessment = Assessment::with([
            'domains' => fn ($q) => $q->orderBy('sort_order'),
            'questions' => fn ($q) => $q->orderBy('sort_order')->with(['domain', 'options']),
        ])->withCount(['attempts', 'results'])->findOrFail($id);

        // Admin may inspect answer keys and scoring values
        $assessment->questions->each(function ($q) {
            $q->options->each->makeVisible(['is_correct', 'score_value']);
        });

        return response()->json([
            'success' => true,
            'data' => $assessment,
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'type' => ['required', Rule::in([Assessment::TYPE_RIASEC, Assessment::TYPE_ACADEMIC])],
            'code' => ['required', 'string', 'max:60'],
            'title' => ['required', 'string', 'min:3', 'max:180'],
            'description' => ['nullable', 'string'],
            'instructions' => ['nullable', 'string'],
            'duration_minutes' => ['nullable', 'integer', 'min:5', 'max:240'],
            'is_active' => ['boolean'],
        ]);

        $nextVersion = (int) Assessment::where('code', $validated['code'])->max('version') + 1;

        $assessment = DB::transaction(function () use ($validated, $nextVersion, $request): Assessment {
            $created = Assessment::create([
                'type' => $validated['type'],
                'code' => strtoupper(trim($validated['code'])),
                'title' => $validated['title'],
                'description' => $validated['description'] ?? null,
                'instructions' => $validated['instructions'] ?? null,
                'version' => $nextVersion,
                'duration_minutes' => $validated['type'] === Assessment::TYPE_ACADEMIC
                    ? ($validated['duration_minutes'] ?? 30)
                    : null,
                'is_active' => $validated['is_active'] ?? true,
                'created_by' => $request->user()->id,
            ]);

            // Auto-create standard domains for convenience
            $defaultDomains = $validated['type'] === Assessment::TYPE_RIASEC
                ? [
                    ['R', 'Realistic', 1],
                    ['I', 'Investigative', 2],
                    ['A', 'Artistic', 3],
                    ['S', 'Social', 4],
                    ['E', 'Enterprising', 5],
                    ['C', 'Conventional', 6],
                ]
                : [
                    ['NUM', 'Numerik', 1],
                    ['VER', 'Verbal', 2],
                    ['LOG', 'Logika', 3],
                    ['SPA', 'Spasial', 4],
                ];

            foreach ($defaultDomains as [$code, $name, $order]) {
                AssessmentDomain::create([
                    'assessment_id' => $created->id,
                    'code' => $code,
                    'name' => $name,
                    'weight' => 1.00,
                    'sort_order' => $order,
                ]);
            }

            return $created;
        });

        $this->auditLog->log(
            $request->user(),
            'assessment.created',
            'Assessment',
            $assessment->id,
            "Membuat tes {$assessment->type} baru: {$assessment->title} (v{$assessment->version}).",
            null,
            $assessment->toArray(),
            $request
        );

        return response()->json([
            'success' => true,
            'message' => 'Tes berhasil dibuat.',
            'data' => $assessment->load('domains'),
        ], 201);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        $assessment = Assessment::findOrFail($id);

        $validated = $request->validate([
            'title' => ['sometimes', 'required', 'string', 'min:3', 'max:180'],
            'description' => ['nullable', 'string'],
            'instructions' => ['nullable', 'string'],
            'duration_minutes' => ['nullable', 'integer', 'min:5', 'max:240'],
            'is_active' => ['sometimes', 'boolean'],
        ]);

        $oldValues = $assessment->only(['title', 'description', 'instructions', 'duration_minutes', 'is_active']);
        $assessment->update($validated);

        $this->auditLog->log(
            $request->user(),
            'assessment.updated',
            'Assessment',
            $assessment->id,
            "Memperbarui informasi tes {$assessment->title} (v{$assessment->version}).",
            $oldValues,
            $assessment->only(['title', 'description', 'instructions', 'duration_minutes', 'is_active']),
            $request
        );

        return response()->json([
            'success' => true,
            'message' => 'Tes berhasil diperbarui.',
            'data' => $assessment->fresh()->load('domains'),
        ]);
    }

    public function archive(Request $request, int $id): JsonResponse
    {
        $assessment = Assessment::findOrFail($id);
        $assessment->update([
            'is_active' => false,
            'archived_at' => now(),
        ]);

        $this->auditLog->log(
            $request->user(),
            'assessment.archived',
            'Assessment',
            $assessment->id,
            "Mengarsipkan tes {$assessment->title} (v{$assessment->version}). Riwayat hasil siswa tetap dipertahankan.",
            null,
            ['is_active' => false, 'archived_at' => $assessment->archived_at?->toIso8601String()],
            $request
        );

        return response()->json([
            'success' => true,
            'message' => 'Tes berhasil diarsipkan.',
            'data' => $assessment->fresh(),
        ]);
    }

    public function newVersion(Request $request, int $id): JsonResponse
    {
        $source = Assessment::with(['domains', 'questions.options'])->findOrFail($id);

        $cloned = DB::transaction(function () use ($source, $request): Assessment {
            $maxVersion = (int) Assessment::where('code', $source->code)->max('version');

            // Deactivate previous active versions of the same code without altering historical results
            Assessment::where('code', $source->code)->update(['is_active' => false]);

            $newAssessment = Assessment::create([
                'type' => $source->type,
                'code' => $source->code,
                'title' => $source->title,
                'description' => $source->description,
                'instructions' => $source->instructions,
                'version' => $maxVersion + 1,
                'duration_minutes' => $source->duration_minutes,
                'is_active' => true,
                'created_by' => $request->user()->id,
            ]);

            $domainMap = [];
            foreach ($source->domains as $d) {
                $newDomain = AssessmentDomain::create([
                    'assessment_id' => $newAssessment->id,
                    'code' => $d->code,
                    'name' => $d->name,
                    'description' => $d->description,
                    'weight' => $d->weight,
                    'sort_order' => $d->sort_order,
                ]);
                $domainMap[$d->id] = $newDomain->id;
            }

            foreach ($source->questions as $q) {
                $newQ = AssessmentQuestion::create([
                    'assessment_id' => $newAssessment->id,
                    'domain_id' => $domainMap[$q->domain_id] ?? reset($domainMap),
                    'question_text' => $q->question_text,
                    'question_type' => $q->question_type,
                    'is_reversed' => $q->is_reversed,
                    'weight' => $q->weight,
                    'sort_order' => $q->sort_order,
                    'is_active' => $q->is_active,
                ]);

                foreach ($q->options as $opt) {
                    AssessmentOption::create([
                        'question_id' => $newQ->id,
                        'option_label' => $opt->option_label,
                        'option_text' => $opt->option_text,
                        'score_value' => $opt->score_value,
                        'is_correct' => $opt->is_correct,
                        'sort_order' => $opt->sort_order,
                    ]);
                }
            }

            return $newAssessment;
        });

        $this->auditLog->log(
            $request->user(),
            'assessment.version_created',
            'Assessment',
            $cloned->id,
            "Membuat versi baru v{$cloned->version} dari tes {$source->title} (sumber v{$source->version}).",
            ['source_version' => $source->version],
            ['new_version' => $cloned->version],
            $request
        );

        return response()->json([
            'success' => true,
            'message' => "Versi baru v{$cloned->version} berhasil dibuat.",
            'data' => $cloned->load('domains')->loadCount('questions'),
        ], 201);
    }

    public function storeDomain(Request $request, int $assessmentId): JsonResponse
    {
        $assessment = Assessment::findOrFail($assessmentId);

        $validated = $request->validate([
            'code' => ['required', 'string', 'max:20'],
            'name' => ['required', 'string', 'max:120'],
            'description' => ['nullable', 'string'],
            'weight' => ['nullable', 'numeric', 'min:0.1', 'max:10'],
            'sort_order' => ['nullable', 'integer', 'min:0'],
        ]);

        $domain = AssessmentDomain::create([
            'assessment_id' => $assessment->id,
            'code' => strtoupper(trim($validated['code'])),
            'name' => $validated['name'],
            'description' => $validated['description'] ?? null,
            'weight' => $validated['weight'] ?? 1.00,
            'sort_order' => $validated['sort_order'] ?? ($assessment->domains()->count() + 1),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Domain tes berhasil ditambahkan.',
            'data' => $domain,
        ], 201);
    }

    public function updateDomain(Request $request, int $domainId): JsonResponse
    {
        $domain = AssessmentDomain::findOrFail($domainId);

        $validated = $request->validate([
            'name' => ['sometimes', 'required', 'string', 'max:120'],
            'description' => ['nullable', 'string'],
            'weight' => ['sometimes', 'numeric', 'min:0.1', 'max:10'],
            'sort_order' => ['sometimes', 'integer', 'min:0'],
        ]);

        $domain->update($validated);

        return response()->json([
            'success' => true,
            'message' => 'Domain tes berhasil diperbarui.',
            'data' => $domain->fresh(),
        ]);
    }
}
