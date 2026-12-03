<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\Major;
use App\Models\RecommendationConfig;
use App\Services\AuditLogService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class AdminRecommendationConfigController extends Controller
{
    public function __construct(private readonly AuditLogService $auditLog)
    {
    }

    public function index(): JsonResponse
    {
        $active = RecommendationConfig::where('is_active', true)
            ->with('creator:id,name,email')
            ->latest('version')
            ->first();

        $history = RecommendationConfig::with('creator:id,name,email')
            ->orderByDesc('version')
            ->get();

        return response()->json([
            'success' => true,
            'data' => [
                'active_config' => $active,
                'history' => $history,
            ],
        ]);
    }

    public function update(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'interest_weight' => ['required', 'numeric', 'min:0', 'max:100'],
            'academic_weight' => ['required', 'numeric', 'min:0', 'max:100'],
            'algorithm_name' => ['nullable', 'string', 'max:120'],
            'notes' => ['nullable', 'string', 'max:1000'],
        ]);

        $sum = round((float) $validated['interest_weight'] + (float) $validated['academic_weight'], 2);
        if (abs($sum - 100.0) > 0.01) {
            return response()->json([
                'success' => false,
                'message' => 'Total bobot Kecocokan Minat dan Kecocokan Akademik harus tepat 100%.',
                'errors' => [
                    'interest_weight' => ['Jumlah interest_weight + academic_weight harus sama dengan 100.'],
                ],
            ], 422);
        }

        $previous = RecommendationConfig::where('is_active', true)->latest('version')->first();

        // Create a NEW immutable version; historical recommendation_runs are NEVER modified.
        $newConfig = DB::transaction(function () use ($validated, $request): RecommendationConfig {
            $nextVersion = (int) RecommendationConfig::max('version') + 1;
            RecommendationConfig::query()->update(['is_active' => false]);

            return RecommendationConfig::create([
                'version' => $nextVersion,
                'interest_weight' => round((float) $validated['interest_weight'], 2),
                'academic_weight' => round((float) $validated['academic_weight'], 2),
                'algorithm_name' => $validated['algorithm_name'] ?? 'majorfit_cosine_attainment_v1',
                'notes' => $validated['notes'] ?? "Pembaruan bobot rekomendasi menjadi {$validated['interest_weight']}% minat / {$validated['academic_weight']}% akademik.",
                'is_active' => true,
                'created_by' => $request->user()->id,
            ]);
        });

        $this->auditLog->log(
            $request->user(),
            'recommendation_config.updated',
            'RecommendationConfig',
            $newConfig->id,
            "Memperbarui konfigurasi algoritma rekomendasi ke versi v{$newConfig->version} (Minat {$newConfig->interest_weight}%, Akademik {$newConfig->academic_weight}%). Rekomendasi historis tetap dipertahankan.",
            $previous ? [
                'version' => $previous->version,
                'interest_weight' => $previous->interest_weight,
                'academic_weight' => $previous->academic_weight,
            ] : null,
            [
                'version' => $newConfig->version,
                'interest_weight' => $newConfig->interest_weight,
                'academic_weight' => $newConfig->academic_weight,
            ],
            $request
        );

        return response()->json([
            'success' => true,
            'message' => "Konfigurasi algoritma rekomendasi versi v{$newConfig->version} berhasil diaktifkan.",
            'data' => $newConfig->load('creator:id,name,email'),
        ], 201);
    }

    public function majorProfiles(): JsonResponse
    {
        $majors = Major::with('domainProfiles')
            ->orderBy('name')
            ->get()
            ->map(static fn (Major $m) => [
                'id' => $m->id,
                'name' => $m->name,
                'category' => $m->category,
                'field_of_study' => $m->field_of_study,
                'is_active' => $m->is_active,
                'riasec_profile' => [
                    'R' => (float) ($m->domainProfiles->where('profile_type', 'riasec')->firstWhere('domain_code', 'R')?->target_score ?? 50),
                    'I' => (float) ($m->domainProfiles->where('profile_type', 'riasec')->firstWhere('domain_code', 'I')?->target_score ?? 50),
                    'A' => (float) ($m->domainProfiles->where('profile_type', 'riasec')->firstWhere('domain_code', 'A')?->target_score ?? 50),
                    'S' => (float) ($m->domainProfiles->where('profile_type', 'riasec')->firstWhere('domain_code', 'S')?->target_score ?? 50),
                    'E' => (float) ($m->domainProfiles->where('profile_type', 'riasec')->firstWhere('domain_code', 'E')?->target_score ?? 50),
                    'C' => (float) ($m->domainProfiles->where('profile_type', 'riasec')->firstWhere('domain_code', 'C')?->target_score ?? 50),
                ],
                'academic_profile' => [
                    'NUM' => (float) ($m->domainProfiles->where('profile_type', 'academic')->firstWhere('domain_code', 'NUM')?->target_score ?? 65),
                    'VER' => (float) ($m->domainProfiles->where('profile_type', 'academic')->firstWhere('domain_code', 'VER')?->target_score ?? 65),
                    'LOG' => (float) ($m->domainProfiles->where('profile_type', 'academic')->firstWhere('domain_code', 'LOG')?->target_score ?? 65),
                    'SPA' => (float) ($m->domainProfiles->where('profile_type', 'academic')->firstWhere('domain_code', 'SPA')?->target_score ?? 65),
                ],
            ]);

        return response()->json([
            'success' => true,
            'data' => $majors,
        ]);
    }
}
