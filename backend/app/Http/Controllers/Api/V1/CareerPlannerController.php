<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\CareerPlan;
use App\Models\CareerPlanTask;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Gate;
use Illuminate\Validation\Rule;

class CareerPlannerController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $plans = CareerPlan::where('user_id', $request->user()->id)
            ->with([
                'tasks',
                'targetMajor:id,name,category',
                'targetCareer:id,title,category',
            ])
            ->latest()
            ->get()
            ->map(fn (CareerPlan $plan) => $this->formatPlan($plan));

        return response()->json([
            'success' => true,
            'data' => $plans,
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'title' => ['required', 'string', 'min:3', 'max:200'],
            'plan_type' => ['required', Rule::in(['education', 'career'])],
            'target_major_id' => ['nullable', 'integer', 'exists:majors,id'],
            'target_career_id' => ['nullable', 'integer', 'exists:careers,id'],
            'target_date' => ['nullable', 'date'],
            'description' => ['nullable', 'string', 'max:2000'],
            'status' => ['nullable', Rule::in(['active', 'completed', 'paused'])],
        ]);

        // Security: user_id always comes from authenticated user, never from request body.
        $plan = CareerPlan::create([
            'user_id' => $request->user()->id,
            'title' => $validated['title'],
            'plan_type' => $validated['plan_type'],
            'target_major_id' => $validated['target_major_id'] ?? null,
            'target_career_id' => $validated['target_career_id'] ?? null,
            'target_date' => $validated['target_date'] ?? null,
            'description' => $validated['description'] ?? null,
            'status' => $validated['status'] ?? 'active',
        ]);

        $plan->load(['tasks', 'targetMajor:id,name,category', 'targetCareer:id,title,category']);

        return response()->json([
            'success' => true,
            'message' => 'Rencana pendidikan/karier berhasil dibuat.',
            'data' => $this->formatPlan($plan),
        ], 201);
    }

    public function update(Request $request, CareerPlan $careerPlan): JsonResponse
    {
        Gate::authorize('update', $careerPlan);

        $validated = $request->validate([
            'title' => ['sometimes', 'required', 'string', 'min:3', 'max:200'],
            'plan_type' => ['sometimes', 'required', Rule::in(['education', 'career'])],
            'target_major_id' => ['nullable', 'integer', 'exists:majors,id'],
            'target_career_id' => ['nullable', 'integer', 'exists:careers,id'],
            'target_date' => ['nullable', 'date'],
            'description' => ['nullable', 'string', 'max:2000'],
            'status' => ['sometimes', 'required', Rule::in(['active', 'completed', 'paused'])],
        ]);

        $careerPlan->update($validated);
        $careerPlan->load(['tasks', 'targetMajor:id,name,category', 'targetCareer:id,title,category']);

        return response()->json([
            'success' => true,
            'message' => 'Rencana berhasil diperbarui.',
            'data' => $this->formatPlan($careerPlan),
        ]);
    }

    public function destroy(CareerPlan $careerPlan): JsonResponse
    {
        Gate::authorize('delete', $careerPlan);
        $careerPlan->delete();

        return response()->json([
            'success' => true,
            'message' => 'Rencana berhasil dihapus.',
        ]);
    }

    public function storeTask(Request $request, CareerPlan $careerPlan): JsonResponse
    {
        Gate::authorize('update', $careerPlan);

        $validated = $request->validate([
            'title' => ['required', 'string', 'min:2', 'max:200'],
            'notes' => ['nullable', 'string', 'max:2000'],
            'due_date' => ['nullable', 'date'],
            'priority' => ['nullable', Rule::in(['low', 'medium', 'high'])],
            'status' => ['nullable', Rule::in(['todo', 'in_progress', 'done'])],
        ]);

        $maxOrder = (int) $careerPlan->tasks()->max('sort_order');

        $task = $careerPlan->tasks()->create([
            'title' => $validated['title'],
            'notes' => $validated['notes'] ?? null,
            'due_date' => $validated['due_date'] ?? null,
            'priority' => $validated['priority'] ?? 'medium',
            'status' => $validated['status'] ?? 'todo',
            'sort_order' => $maxOrder + 1,
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Tugas berhasil ditambahkan.',
            'data' => $task,
        ], 201);
    }

    public function updateTask(Request $request, CareerPlanTask $task): JsonResponse
    {
        Gate::authorize('update', $task->plan);

        $validated = $request->validate([
            'title' => ['sometimes', 'required', 'string', 'min:2', 'max:200'],
            'notes' => ['nullable', 'string', 'max:2000'],
            'due_date' => ['nullable', 'date'],
            'priority' => ['sometimes', 'required', Rule::in(['low', 'medium', 'high'])],
            'status' => ['sometimes', 'required', Rule::in(['todo', 'in_progress', 'done'])],
            'sort_order' => ['sometimes', 'integer', 'min:0'],
        ]);

        $task->update($validated);

        return response()->json([
            'success' => true,
            'message' => 'Tugas berhasil diperbarui.',
            'data' => $task->fresh(),
        ]);
    }

    public function destroyTask(CareerPlanTask $task): JsonResponse
    {
        Gate::authorize('delete', $task->plan);
        $task->delete();

        return response()->json([
            'success' => true,
            'message' => 'Tugas berhasil dihapus.',
        ]);
    }

    private function formatPlan(CareerPlan $plan): array
    {
        $total = $plan->tasks->count();
        $done = $plan->tasks->where('status', 'done')->count();

        return [
            'id' => $plan->id,
            'title' => $plan->title,
            'plan_type' => $plan->plan_type,
            'target_major_id' => $plan->target_major_id,
            'target_major' => $plan->targetMajor,
            'target_career_id' => $plan->target_career_id,
            'target_career' => $plan->targetCareer,
            'target_date' => $plan->target_date?->format('Y-m-d'),
            'description' => $plan->description,
            'status' => $plan->status,
            'total_tasks' => $total,
            'completed_tasks' => $done,
            'progress_percent' => $total > 0 ? round(($done / $total) * 100, 1) : 0.0,
            'tasks' => $plan->tasks->values(),
            'created_at' => $plan->created_at?->toIso8601String(),
        ];
    }
}
