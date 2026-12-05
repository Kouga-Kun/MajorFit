<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\Career;
use App\Services\AuditLogService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

class AdminCareerController extends Controller
{
    public function __construct(private readonly AuditLogService $auditLog)
    {
    }

    public function index(Request $request): JsonResponse
    {
        $search = trim((string) $request->query('search', ''));
        $category = $request->query('category');
        $majorId = $request->query('major_id') ? (int) $request->query('major_id') : null;
        $perPage = min(200, max(10, (int) $request->query('per_page', 20)));

        $paginated = Career::query()
            ->with('majors:id,name')
            ->when($search !== '', function ($q) use ($search) {
                $q->where(function ($sub) use ($search) {
                    $sub->where('title', 'like', "%{$search}%")
                        ->orWhere('category', 'like', "%{$search}%")
                        ->orWhereHas('majors', fn ($m) => $m->where('name', 'like', "%{$search}%"));
                });
            })
            ->when($category, fn ($q) => $q->where('category', $category))
            ->when($majorId, fn ($q) => $q->whereHas('majors', fn ($m) => $m->where('majors.id', $majorId)))
            ->orderBy('title')
            ->paginate($perPage);

        return response()->json([
            'success' => true,
            'data' => $paginated->items(),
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
            'title' => ['required', 'string', 'min:2', 'max:180'],
            'category' => ['required', 'string', 'max:100'],
            'description' => ['required', 'string'],
            'responsibilities' => ['nullable', 'array'],
            'required_skills' => ['nullable', 'array'],
            'education_requirements' => ['nullable', 'string'],
            'career_path' => ['nullable', 'array'],
            'growth_outlook' => ['nullable', 'string'],
            'is_active' => ['boolean'],
            'major_ids' => ['nullable', 'array'],
            'major_ids.*' => ['integer', 'exists:majors,id'],
        ]);

        $slug = Str::slug($validated['title']);
        if (Career::withTrashed()->where('slug', $slug)->exists()) {
            $slug .= '-'.Str::lower(Str::random(4));
        }

        $career = Career::create(array_merge(
            collect($validated)->except('major_ids')->all(),
            ['slug' => $slug, 'is_active' => $validated['is_active'] ?? true]
        ));

        if (! empty($validated['major_ids'])) {
            $career->majors()->sync($validated['major_ids']);
        }

        $this->auditLog->log(
            $request->user(),
            'career.created',
            'Career',
            $career->id,
            "Menambahkan profesi baru: {$career->title}.",
            null,
            $career->only(['title', 'category', 'is_active']),
            $request
        );

        return response()->json([
            'success' => true,
            'message' => 'Profesi berhasil ditambahkan.',
            'data' => $career->load('majors:id,name'),
        ], 201);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        $career = Career::findOrFail($id);

        $validated = $request->validate([
            'title' => ['sometimes', 'required', 'string', 'min:2', 'max:180'],
            'category' => ['sometimes', 'required', 'string', 'max:100'],
            'description' => ['sometimes', 'required', 'string'],
            'responsibilities' => ['nullable', 'array'],
            'required_skills' => ['nullable', 'array'],
            'education_requirements' => ['nullable', 'string'],
            'career_path' => ['nullable', 'array'],
            'growth_outlook' => ['nullable', 'string'],
            'is_active' => ['sometimes', 'boolean'],
            'major_ids' => ['nullable', 'array'],
            'major_ids.*' => ['integer', 'exists:majors,id'],
        ]);

        $oldValues = $career->only(['title', 'category', 'is_active']);
        $career->update(collect($validated)->except('major_ids')->all());

        if (array_key_exists('major_ids', $validated)) {
            $career->majors()->sync($validated['major_ids'] ?? []);
        }

        $this->auditLog->log(
            $request->user(),
            'career.updated',
            'Career',
            $career->id,
            "Memperbarui profesi {$career->title}.",
            $oldValues,
            $career->only(['title', 'category', 'is_active']),
            $request
        );

        return response()->json([
            'success' => true,
            'message' => 'Profesi berhasil diperbarui.',
            'data' => $career->fresh()->load('majors:id,name'),
        ]);
    }

    public function destroy(Request $request, int $id): JsonResponse
    {
        $career = Career::findOrFail($id);
        $career->update(['is_active' => false]);
        $career->delete();

        $this->auditLog->log(
            $request->user(),
            'career.archived',
            'Career',
            $career->id,
            "Mengarsipkan profesi {$career->title}.",
            ['is_active' => true],
            ['is_active' => false],
            $request
        );

        return response()->json([
            'success' => true,
            'message' => 'Profesi berhasil diarsipkan.',
        ]);
    }
}
