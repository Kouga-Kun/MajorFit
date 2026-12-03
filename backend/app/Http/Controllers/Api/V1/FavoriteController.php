<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Career;
use App\Models\Major;
use App\Models\Scholarship;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class FavoriteController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $user = $request->user();

        return response()->json([
            'success' => true,
            'data' => [
                'majors' => $user->savedMajors()->where('is_active', true)->orderByDesc('saved_majors.created_at')->get(),
                'careers' => $user->savedCareers()->where('is_active', true)->orderByDesc('saved_careers.created_at')->get(),
                'scholarships' => $user->savedScholarships()->where('status', '!=', 'archived')->orderByDesc('saved_scholarships.created_at')->get(),
            ],
        ]);
    }

    public function majors(Request $request): JsonResponse
    {
        return response()->json([
            'success' => true,
            'data' => $request->user()->savedMajors()->where('is_active', true)->orderByDesc('saved_majors.created_at')->get(),
        ]);
    }

    public function saveMajor(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'major_id' => ['required', 'integer', 'exists:majors,id'],
        ]);

        $major = Major::where('is_active', true)->findOrFail($validated['major_id']);
        $request->user()->savedMajors()->syncWithoutDetaching([$major->id]);

        return response()->json([
            'success' => true,
            'message' => "Jurusan {$major->name} ditambahkan ke favorit.",
        ], 201);
    }

    public function removeMajor(Request $request, int $majorId): JsonResponse
    {
        $request->user()->savedMajors()->detach($majorId);

        return response()->json([
            'success' => true,
            'message' => 'Jurusan dihapus dari favorit.',
        ]);
    }

    public function careers(Request $request): JsonResponse
    {
        return response()->json([
            'success' => true,
            'data' => $request->user()->savedCareers()->where('is_active', true)->orderByDesc('saved_careers.created_at')->get(),
        ]);
    }

    public function saveCareer(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'career_id' => ['required', 'integer', 'exists:careers,id'],
        ]);

        $career = Career::where('is_active', true)->findOrFail($validated['career_id']);
        $request->user()->savedCareers()->syncWithoutDetaching([$career->id]);

        return response()->json([
            'success' => true,
            'message' => "Profesi {$career->title} ditambahkan ke favorit.",
        ], 201);
    }

    public function removeCareer(Request $request, int $careerId): JsonResponse
    {
        $request->user()->savedCareers()->detach($careerId);

        return response()->json([
            'success' => true,
            'message' => 'Profesi dihapus dari favorit.',
        ]);
    }

    public function scholarships(Request $request): JsonResponse
    {
        return response()->json([
            'success' => true,
            'data' => $request->user()->savedScholarships()->where('status', '!=', 'archived')->orderByDesc('saved_scholarships.created_at')->get(),
        ]);
    }

    public function saveScholarship(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'scholarship_id' => ['required', 'integer', 'exists:scholarships,id'],
        ]);

        $scholarship = Scholarship::where('status', '!=', 'archived')->findOrFail($validated['scholarship_id']);
        $request->user()->savedScholarships()->syncWithoutDetaching([$scholarship->id]);

        return response()->json([
            'success' => true,
            'message' => "Beasiswa {$scholarship->name} ditambahkan ke favorit.",
        ], 201);
    }

    public function removeScholarship(Request $request, int $scholarshipId): JsonResponse
    {
        $request->user()->savedScholarships()->detach($scholarshipId);

        return response()->json([
            'success' => true,
            'message' => 'Beasiswa dihapus dari favorit.',
        ]);
    }
}
