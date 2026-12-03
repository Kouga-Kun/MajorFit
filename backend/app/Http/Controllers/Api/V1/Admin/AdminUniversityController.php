<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\StudyProgram;
use App\Models\University;
use App\Services\AuditLogService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

class AdminUniversityController extends Controller
{
    public function __construct(private readonly AuditLogService $auditLog)
    {
    }

    public function index(Request $request): JsonResponse
    {
        $search = trim((string) $request->query('search', ''));
        $type = $request->query('type');
        $perPage = min(50, max(10, (int) $request->query('per_page', 15)));

        $paginated = University::query()
            ->withCount('studyPrograms')
            ->when($search !== '', function ($q) use ($search) {
                $q->where(function ($sub) use ($search) {
                    $sub->where('name', 'like', "%{$search}%")
                        ->orWhere('short_name', 'like', "%{$search}%")
                        ->orWhere('location_city', 'like', "%{$search}%")
                        ->orWhere('location_province', 'like', "%{$search}%");
                });
            })
            ->when($type, fn ($q) => $q->where('type', $type))
            ->orderByDesc('study_programs_count')
            ->orderBy('name')
            ->paginate($perPage);

        $univIds = collect($paginated->items())->pluck('id')->all();
        $previewMap = [];
        if (! empty($univIds)) {
            $programs = StudyProgram::whereIn('university_id', $univIds)
                ->with('major:id,name')
                ->orderBy('name')
                ->get();
            foreach ($programs as $sp) {
                $uid = $sp->university_id;
                if (! isset($previewMap[$uid])) {
                    $previewMap[$uid] = [];
                }
                if (count($previewMap[$uid]) < 12) {
                    $previewMap[$uid][] = $sp;
                }
            }
        }

        $items = collect($paginated->items())->map(static function (University $u) use ($previewMap) {
            $arr = $u->toArray();
            $arr['study_programs'] = $previewMap[$u->id] ?? [];
            return $arr;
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
            'name' => ['required', 'string', 'min:3', 'max:200'],
            'short_name' => ['nullable', 'string', 'max:40'],
            'logo_url' => ['nullable', 'url', 'max:255'],
            'location_city' => ['required', 'string', 'max:120'],
            'location_province' => ['required', 'string', 'max:120'],
            'type' => ['required', Rule::in(['PTN', 'PTS', 'PTK', 'Politeknik'])],
            'description' => ['required', 'string'],
            'official_website' => ['nullable', 'url', 'max:255'],
            'contact_email' => ['nullable', 'email', 'max:160'],
            'contact_phone' => ['nullable', 'string', 'max:60'],
            'is_active' => ['boolean'],
        ]);

        $slug = Str::slug($validated['name']);
        if (University::withTrashed()->where('slug', $slug)->exists()) {
            $slug .= '-'.Str::lower(Str::random(4));
        }

        $university = University::create(array_merge($validated, [
            'slug' => $slug,
            'is_active' => $validated['is_active'] ?? true,
        ]));

        $this->auditLog->log(
            $request->user(),
            'university.created',
            'University',
            $university->id,
            "Menambahkan universitas baru: {$university->name} ({$university->type}).",
            null,
            $university->only(['name', 'type', 'location_city', 'official_website']),
            $request
        );

        return response()->json([
            'success' => true,
            'message' => 'Universitas berhasil ditambahkan.',
            'data' => $university->load('studyPrograms'),
        ], 201);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        $university = University::findOrFail($id);

        $validated = $request->validate([
            'name' => ['sometimes', 'required', 'string', 'min:3', 'max:200'],
            'short_name' => ['nullable', 'string', 'max:40'],
            'logo_url' => ['nullable', 'url', 'max:255'],
            'location_city' => ['sometimes', 'required', 'string', 'max:120'],
            'location_province' => ['sometimes', 'required', 'string', 'max:120'],
            'type' => ['sometimes', 'required', Rule::in(['PTN', 'PTS', 'PTK', 'Politeknik'])],
            'description' => ['sometimes', 'required', 'string'],
            'official_website' => ['nullable', 'url', 'max:255'],
            'contact_email' => ['nullable', 'email', 'max:160'],
            'contact_phone' => ['nullable', 'string', 'max:60'],
            'is_active' => ['sometimes', 'boolean'],
        ]);

        $oldValues = $university->only(['name', 'type', 'location_city', 'official_website', 'is_active']);
        $university->update($validated);

        $this->auditLog->log(
            $request->user(),
            'university.updated',
            'University',
            $university->id,
            "Memperbarui informasi universitas {$university->name}.",
            $oldValues,
            $university->only(['name', 'type', 'location_city', 'official_website', 'is_active']),
            $request
        );

        return response()->json([
            'success' => true,
            'message' => 'Universitas berhasil diperbarui.',
            'data' => $university->fresh()->load('studyPrograms.major:id,name'),
        ]);
    }

    public function destroy(Request $request, int $id): JsonResponse
    {
        $university = University::findOrFail($id);
        $university->update(['is_active' => false]);
        $university->delete();

        $this->auditLog->log(
            $request->user(),
            'university.archived',
            'University',
            $university->id,
            "Mengarsipkan universitas {$university->name}.",
            ['is_active' => true],
            ['is_active' => false],
            $request
        );

        return response()->json([
            'success' => true,
            'message' => 'Universitas berhasil diarsipkan.',
        ]);
    }

    public function storeProgram(Request $request, int $universityId): JsonResponse
    {
        $university = University::findOrFail($universityId);

        $validated = $request->validate([
            'name' => ['required', 'string', 'min:2', 'max:200'],
            'major_id' => ['nullable', 'integer', 'exists:majors,id'],
            'degree_level' => ['required', Rule::in(['D1', 'D2', 'D3', 'D4', 'S1', 'S2', 'S2 Terapan', 'S3', 'Profesi', 'Spesialis'])],
            'faculty' => ['nullable', 'string', 'max:180'],
            'description' => ['nullable', 'string'],
            'official_url' => ['nullable', 'url', 'max:255'],
            'is_active' => ['boolean'],
        ]);

        $program = $university->studyPrograms()->create(array_merge($validated, [
            'is_active' => $validated['is_active'] ?? true,
        ]));

        $this->auditLog->log(
            $request->user(),
            'study_program.created',
            'StudyProgram',
            $program->id,
            "Menambahkan program studi {$program->degree_level} {$program->name} pada {$university->name}.",
            null,
            $program->only(['name', 'degree_level', 'major_id', 'faculty']),
            $request
        );

        return response()->json([
            'success' => true,
            'message' => 'Program studi berhasil ditambahkan.',
            'data' => $program->load('major:id,name'),
        ], 201);
    }

    public function updateProgram(Request $request, int $programId): JsonResponse
    {
        $program = StudyProgram::with('university')->findOrFail($programId);

        $validated = $request->validate([
            'name' => ['sometimes', 'required', 'string', 'min:2', 'max:200'],
            'major_id' => ['nullable', 'integer', 'exists:majors,id'],
            'degree_level' => ['sometimes', 'required', Rule::in(['D1', 'D2', 'D3', 'D4', 'S1', 'S2', 'S2 Terapan', 'S3', 'Profesi', 'Spesialis'])],
            'faculty' => ['nullable', 'string', 'max:180'],
            'description' => ['nullable', 'string'],
            'official_url' => ['nullable', 'url', 'max:255'],
            'is_active' => ['sometimes', 'boolean'],
        ]);

        $program->update($validated);

        $this->auditLog->log(
            $request->user(),
            'study_program.updated',
            'StudyProgram',
            $program->id,
            "Memperbarui program studi {$program->name} di {$program->university?->name}.",
            null,
            $program->only(['name', 'degree_level', 'major_id', 'is_active']),
            $request
        );

        return response()->json([
            'success' => true,
            'message' => 'Program studi berhasil diperbarui.',
            'data' => $program->fresh()->load('major:id,name'),
        ]);
    }

    public function destroyProgram(Request $request, int $programId): JsonResponse
    {
        $program = StudyProgram::with('university')->findOrFail($programId);
        $program->update(['is_active' => false]);
        $program->delete();

        $this->auditLog->log(
            $request->user(),
            'study_program.archived',
            'StudyProgram',
            $program->id,
            "Mengarsipkan program studi {$program->name} di {$program->university?->name}.",
            null,
            ['is_active' => false],
            $request
        );

        return response()->json([
            'success' => true,
            'message' => 'Program studi berhasil diarsipkan.',
        ]);
    }
}
