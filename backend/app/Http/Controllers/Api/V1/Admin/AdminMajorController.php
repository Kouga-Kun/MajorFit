<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\Major;
use App\Models\MajorDomainProfile;
use App\Services\AuditLogService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class AdminMajorController extends Controller
{
    public function __construct(private readonly AuditLogService $auditLog)
    {
    }

    public function index(Request $request): JsonResponse
    {
        $search = trim((string) $request->query('search', ''));
        $category = $request->query('category');
        $perPage = min(50, max(10, (int) $request->query('per_page', 15)));

        $paginated = Major::query()
            ->with(['domainProfiles', 'careers:id,title'])
            ->withCount(['careers', 'studyPrograms'])
            ->when($search !== '', function ($q) use ($search) {
                $q->where(function ($sub) use ($search) {
                    $sub->where('name', 'like', "%{$search}%")
                        ->orWhere('field_of_study', 'like', "%{$search}%");
                });
            })
            ->when($category, fn ($q) => $q->where('category', $category))
            ->orderBy('name')
            ->paginate($perPage);

        $items = collect($paginated->items())->map(fn (Major $m) => $this->formatMajor($m));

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
            'name' => ['required', 'string', 'min:2', 'max:180'],
            'category' => ['required', 'string', 'max:80'],
            'field_of_study' => ['required', 'string', 'max:120'],
            'degree_level' => ['nullable', 'string', 'max:20'],
            'short_description' => ['nullable', 'string', 'max:300'],
            'description' => ['required', 'string'],
            'core_courses' => ['nullable', 'array'],
            'required_competencies' => ['nullable', 'array'],
            'career_outlook' => ['nullable', 'string'],
            'is_active' => ['boolean'],
            'career_ids' => ['nullable', 'array'],
            'career_ids.*' => ['integer', 'exists:careers,id'],
            'riasec_profile' => ['nullable', 'array'],
            'academic_profile' => ['nullable', 'array'],
        ]);

        $slug = Str::slug($validated['name']);
        if (Major::withTrashed()->where('slug', $slug)->exists()) {
            $slug .= '-'.Str::lower(Str::random(4));
        }

        $major = DB::transaction(function () use ($validated, $slug): Major {
            $created = Major::create([
                'slug' => $slug,
                'name' => $validated['name'],
                'category' => $validated['category'],
                'field_of_study' => $validated['field_of_study'],
                'degree_level' => $validated['degree_level'] ?? 'S1',
                'short_description' => $validated['short_description'] ?? null,
                'description' => $validated['description'],
                'core_courses' => $validated['core_courses'] ?? [],
                'required_competencies' => $validated['required_competencies'] ?? [],
                'career_outlook' => $validated['career_outlook'] ?? null,
                'is_active' => $validated['is_active'] ?? true,
            ]);

            if (! empty($validated['career_ids'])) {
                $created->careers()->sync($validated['career_ids']);
            }

            $this->syncDomainProfiles($created, $validated['riasec_profile'] ?? [], $validated['academic_profile'] ?? []);

            return $created->load(['domainProfiles', 'careers:id,title'])->loadCount(['careers', 'studyPrograms']);
        });

        $this->auditLog->log(
            $request->user(),
            'major.created',
            'Major',
            $major->id,
            "Menambahkan jurusan baru: {$major->name} ({$major->category}).",
            null,
            $major->only(['name', 'category', 'field_of_study', 'is_active']),
            $request
        );

        return response()->json([
            'success' => true,
            'message' => 'Jurusan berhasil ditambahkan.',
            'data' => $this->formatMajor($major),
        ], 201);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        $major = Major::with('domainProfiles')->findOrFail($id);

        $validated = $request->validate([
            'name' => ['sometimes', 'required', 'string', 'min:2', 'max:180'],
            'category' => ['sometimes', 'required', 'string', 'max:80'],
            'field_of_study' => ['sometimes', 'required', 'string', 'max:120'],
            'degree_level' => ['nullable', 'string', 'max:20'],
            'short_description' => ['nullable', 'string', 'max:300'],
            'description' => ['sometimes', 'required', 'string'],
            'core_courses' => ['nullable', 'array'],
            'required_competencies' => ['nullable', 'array'],
            'career_outlook' => ['nullable', 'string'],
            'is_active' => ['sometimes', 'boolean'],
            'career_ids' => ['nullable', 'array'],
            'career_ids.*' => ['integer', 'exists:careers,id'],
            'riasec_profile' => ['nullable', 'array'],
            'academic_profile' => ['nullable', 'array'],
        ]);

        $oldValues = $major->only(['name', 'category', 'field_of_study', 'is_active']);

        DB::transaction(function () use ($major, $validated): void {
            $major->update(collect($validated)->except(['career_ids', 'riasec_profile', 'academic_profile'])->all());

            if (array_key_exists('career_ids', $validated)) {
                $major->careers()->sync($validated['career_ids'] ?? []);
            }

            if (isset($validated['riasec_profile']) || isset($validated['academic_profile'])) {
                $this->syncDomainProfiles(
                    $major,
                    $validated['riasec_profile'] ?? [],
                    $validated['academic_profile'] ?? []
                );
            }
        });

        $major->refresh()->load(['domainProfiles', 'careers:id,title'])->loadCount(['careers', 'studyPrograms']);

        $this->auditLog->log(
            $request->user(),
            'major.updated',
            'Major',
            $major->id,
            "Memperbarui data jurusan {$major->name}.",
            $oldValues,
            $major->only(['name', 'category', 'field_of_study', 'is_active']),
            $request
        );

        return response()->json([
            'success' => true,
            'message' => 'Data jurusan berhasil diperbarui.',
            'data' => $this->formatMajor($major),
        ]);
    }

    public function updateProfiles(Request $request, int $id): JsonResponse
    {
        $major = Major::with('domainProfiles')->findOrFail($id);

        $validated = $request->validate([
            'riasec_profile' => ['required', 'array'],
            'riasec_profile.R' => ['required', 'numeric', 'min:0', 'max:100'],
            'riasec_profile.I' => ['required', 'numeric', 'min:0', 'max:100'],
            'riasec_profile.A' => ['required', 'numeric', 'min:0', 'max:100'],
            'riasec_profile.S' => ['required', 'numeric', 'min:0', 'max:100'],
            'riasec_profile.E' => ['required', 'numeric', 'min:0', 'max:100'],
            'riasec_profile.C' => ['required', 'numeric', 'min:0', 'max:100'],
            'academic_profile' => ['required', 'array'],
            'academic_profile.NUM' => ['required', 'numeric', 'min:0', 'max:100'],
            'academic_profile.VER' => ['required', 'numeric', 'min:0', 'max:100'],
            'academic_profile.LOG' => ['required', 'numeric', 'min:0', 'max:100'],
            'academic_profile.SPA' => ['required', 'numeric', 'min:0', 'max:100'],
        ]);

        $oldSnapshot = [
            'riasec' => $major->domainProfiles->where('profile_type', 'riasec')->pluck('target_score', 'domain_code')->all(),
            'academic' => $major->domainProfiles->where('profile_type', 'academic')->pluck('target_score', 'domain_code')->all(),
        ];

        $this->syncDomainProfiles($major, $validated['riasec_profile'], $validated['academic_profile']);
        $major->refresh()->load(['domainProfiles', 'careers:id,title']);

        $this->auditLog->log(
            $request->user(),
            'major.profiles_updated',
            'Major',
            $major->id,
            "Memperbarui profil kecocokan RIASEC & Akademik jurusan {$major->name}. Rekomendasi historis tidak diubah.",
            $oldSnapshot,
            [
                'riasec' => $validated['riasec_profile'],
                'academic' => $validated['academic_profile'],
            ],
            $request
        );

        return response()->json([
            'success' => true,
            'message' => 'Profil kecocokan jurusan berhasil disimpan.',
            'data' => $this->formatMajor($major),
        ]);
    }

    public function destroy(Request $request, int $id): JsonResponse
    {
        $major = Major::findOrFail($id);
        $major->update(['is_active' => false]);
        $major->delete();

        $this->auditLog->log(
            $request->user(),
            'major.archived',
            'Major',
            $major->id,
            "Mengarsipkan jurusan {$major->name}.",
            ['is_active' => true],
            ['is_active' => false],
            $request
        );

        return response()->json([
            'success' => true,
            'message' => 'Jurusan berhasil diarsipkan.',
        ]);
    }

    private function syncDomainProfiles(Major $major, array $riasec, array $academic): void
    {
        foreach (['R', 'I', 'A', 'S', 'E', 'C'] as $code) {
            if (array_key_exists($code, $riasec)) {
                MajorDomainProfile::updateOrCreate(
                    ['major_id' => $major->id, 'profile_type' => 'riasec', 'domain_code' => $code],
                    ['target_score' => (float) $riasec[$code], 'weight' => 1.00]
                );
            }
        }

        foreach (['NUM', 'VER', 'LOG', 'SPA'] as $code) {
            if (array_key_exists($code, $academic)) {
                MajorDomainProfile::updateOrCreate(
                    ['major_id' => $major->id, 'profile_type' => 'academic', 'domain_code' => $code],
                    ['target_score' => (float) $academic[$code], 'weight' => 1.00]
                );
            }
        }
    }

    private function formatMajor(Major $m): array
    {
        return [
            'id' => $m->id,
            'slug' => $m->slug,
            'name' => $m->name,
            'category' => $m->category,
            'field_of_study' => $m->field_of_study,
            'degree_level' => $m->degree_level,
            'short_description' => $m->short_description,
            'description' => $m->description,
            'core_courses' => $m->core_courses ?? [],
            'required_competencies' => $m->required_competencies ?? [],
            'career_outlook' => $m->career_outlook,
            'is_active' => $m->is_active,
            'careers_count' => $m->careers_count ?? $m->careers->count(),
            'study_programs_count' => $m->study_programs_count ?? 0,
            'careers' => $m->careers,
            'riasec_profile' => $m->domainProfiles->where('profile_type', 'riasec')->pluck('target_score', 'domain_code'),
            'academic_profile' => $m->domainProfiles->where('profile_type', 'academic')->pluck('target_score', 'domain_code'),
        ];
    }
}
