<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\Assessment;
use App\Models\AssessmentResult;
use App\Models\RecommendationRun;
use App\Models\User;
use App\Services\AuditLogService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class AdminStudentController extends Controller
{
    public function __construct(private readonly AuditLogService $auditLog)
    {
    }

    public function index(Request $request): JsonResponse
    {
        $search = trim((string) $request->query('search', ''));
        $educationLevel = $request->query('education_level');
        $gradeLevel = $request->query('grade_level');
        $status = $request->query('status');
        $perPage = min(50, max(10, (int) $request->query('per_page', 15)));

        $paginated = User::where('role', User::ROLE_STUDENT)
            ->with('studentProfile')
            ->withCount([
                'assessmentResults as riasec_count' => fn ($q) => $q->where('assessment_type', Assessment::TYPE_RIASEC),
                'assessmentResults as academic_count' => fn ($q) => $q->where('assessment_type', Assessment::TYPE_ACADEMIC),
                'recommendationRuns as recommendation_count',
            ])
            ->when($search !== '', function ($q) use ($search) {
                $q->where(function ($sub) use ($search) {
                    $sub->where('name', 'like', "%{$search}%")
                        ->orWhere('email', 'like', "%{$search}%")
                        ->orWhereHas('studentProfile', fn ($p) => $p->where('school_name', 'like', "%{$search}%"));
                });
            })
            ->when($educationLevel, fn ($q) => $q->whereHas('studentProfile', fn ($p) => $p->where('education_level', $educationLevel)))
            ->when($gradeLevel, fn ($q) => $q->whereHas('studentProfile', fn ($p) => $p->where('grade_level', $gradeLevel)))
            ->when($status, fn ($q) => $q->where('status', $status))
            ->latest()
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

    public function show(int $id): JsonResponse
    {
        $student = User::where('role', User::ROLE_STUDENT)
            ->with('studentProfile')
            ->findOrFail($id);

        $results = AssessmentResult::where('user_id', $student->id)
            ->with(['details', 'assessment:id,title,type,version'])
            ->latest('calculated_at')
            ->get();

        $recommendations = RecommendationRun::where('user_id', $student->id)
            ->with(['items' => fn ($q) => $q->orderBy('rank')->limit(5), 'items.major:id,name,category'])
            ->latest('generated_at')
            ->get();

        return response()->json([
            'success' => true,
            'data' => [
                'student' => $student,
                'assessment_results' => $results,
                'recommendation_runs' => $recommendations,
                'favorites_count' => [
                    'majors' => $student->savedMajors()->count(),
                    'careers' => $student->savedCareers()->count(),
                    'scholarships' => $student->savedScholarships()->count(),
                ],
                'career_plans_count' => $student->careerPlans()->count(),
            ],
        ]);
    }

    public function updateStatus(Request $request, int $id): JsonResponse
    {
        $student = User::where('role', User::ROLE_STUDENT)->findOrFail($id);

        $validated = $request->validate([
            'status' => ['required', Rule::in([User::STATUS_ACTIVE, User::STATUS_SUSPENDED])],
        ]);

        $oldStatus = $student->status;
        $student->update(['status' => $validated['status']]);

        if ($validated['status'] === User::STATUS_SUSPENDED) {
            $student->tokens()->delete();
        }

        $this->auditLog->log(
            $request->user(),
            'student.status_updated',
            'User',
            $student->id,
            "Mengubah status akun siswa {$student->name} ({$student->email}) dari {$oldStatus} menjadi {$validated['status']}.",
            ['status' => $oldStatus],
            ['status' => $validated['status']],
            $request
        );

        return response()->json([
            'success' => true,
            'message' => 'Status akun siswa berhasil diperbarui.',
            'data' => $student->fresh()->load('studentProfile'),
        ]);
    }
}
