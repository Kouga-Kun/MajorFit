<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\Scholarship;
use App\Services\AuditLogService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

class AdminScholarshipController extends Controller
{
    public function __construct(private readonly AuditLogService $auditLog)
    {
    }

    public function index(Request $request): JsonResponse
    {
        $search = trim((string) $request->query('search', ''));
        $status = $request->query('status');
        $perPage = min(50, max(10, (int) $request->query('per_page', 15)));

        $paginated = Scholarship::query()
            ->with('majors:id,name')
            ->when($search !== '', fn ($q) => $q->where('name', 'like', "%{$search}%")->orWhere('provider', 'like', "%{$search}%"))
            ->when($status, fn ($q) => $q->where('status', $status))
            ->orderByDesc('updated_at')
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
            'name' => ['required', 'string', 'min:3', 'max:200'],
            'provider' => ['required', 'string', 'max:180'],
            'category' => ['required', 'string', 'max:80'],
            'education_level' => ['required', 'string', 'max:80'],
            'description' => ['required', 'string'],
            'requirements' => ['nullable', 'array'],
            'eligibility_criteria' => ['nullable', 'array'],
            'benefits' => ['nullable', 'array'],
            'registration_start' => ['nullable', 'date'],
            'deadline' => ['nullable', 'date'],
            'official_website' => ['nullable', 'url', 'max:255'],
            'status' => ['required', Rule::in(['open', 'upcoming', 'closed', 'archived'])],
            'major_ids' => ['nullable', 'array'],
            'major_ids.*' => ['integer', 'exists:majors,id'],
        ]);

        $slug = Str::slug($validated['name']);
        if (Scholarship::withTrashed()->where('slug', $slug)->exists()) {
            $slug .= '-'.Str::lower(Str::random(4));
        }

        $scholarship = Scholarship::create(array_merge(
            collect($validated)->except('major_ids')->all(),
            [
                'slug' => $slug,
                'last_verified_at' => now(),
            ]
        ));

        if (! empty($validated['major_ids'])) {
            $scholarship->majors()->sync($validated['major_ids']);
        }

        $this->auditLog->log(
            $request->user(),
            'scholarship.created',
            'Scholarship',
            $scholarship->id,
            "Menambahkan beasiswa baru: {$scholarship->name} ({$scholarship->provider}).",
            null,
            $scholarship->only(['name', 'provider', 'status', 'deadline']),
            $request
        );

        return response()->json([
            'success' => true,
            'message' => 'Beasiswa berhasil ditambahkan.',
            'data' => $scholarship->load('majors:id,name'),
        ], 201);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        $scholarship = Scholarship::findOrFail($id);

        $validated = $request->validate([
            'name' => ['sometimes', 'required', 'string', 'min:3', 'max:200'],
            'provider' => ['sometimes', 'required', 'string', 'max:180'],
            'category' => ['sometimes', 'required', 'string', 'max:80'],
            'education_level' => ['sometimes', 'required', 'string', 'max:80'],
            'description' => ['sometimes', 'required', 'string'],
            'requirements' => ['nullable', 'array'],
            'eligibility_criteria' => ['nullable', 'array'],
            'benefits' => ['nullable', 'array'],
            'registration_start' => ['nullable', 'date'],
            'deadline' => ['nullable', 'date'],
            'official_website' => ['nullable', 'url', 'max:255'],
            'status' => ['sometimes', 'required', Rule::in(['open', 'upcoming', 'closed', 'archived'])],
            'major_ids' => ['nullable', 'array'],
            'major_ids.*' => ['integer', 'exists:majors,id'],
        ]);

        $oldValues = $scholarship->only(['name', 'provider', 'status', 'deadline', 'official_website']);

        $scholarship->update(array_merge(
            collect($validated)->except('major_ids')->all(),
            ['last_verified_at' => now()]
        ));

        if (array_key_exists('major_ids', $validated)) {
            $scholarship->majors()->sync($validated['major_ids'] ?? []);
        }

        $this->auditLog->log(
            $request->user(),
            'scholarship.updated',
            'Scholarship',
            $scholarship->id,
            "Memperbarui informasi beasiswa {$scholarship->name}.",
            $oldValues,
            $scholarship->only(['name', 'provider', 'status', 'deadline', 'official_website']),
            $request
        );

        return response()->json([
            'success' => true,
            'message' => 'Beasiswa berhasil diperbarui.',
            'data' => $scholarship->fresh()->load('majors:id,name'),
        ]);
    }

    public function destroy(Request $request, int $id): JsonResponse
    {
        $scholarship = Scholarship::findOrFail($id);
        $scholarship->update(['status' => 'archived']);
        $scholarship->delete();

        $this->auditLog->log(
            $request->user(),
            'scholarship.archived',
            'Scholarship',
            $scholarship->id,
            "Mengarsipkan beasiswa {$scholarship->name}.",
            null,
            ['status' => 'archived'],
            $request
        );

        return response()->json([
            'success' => true,
            'message' => 'Beasiswa berhasil diarsipkan.',
        ]);
    }
}
