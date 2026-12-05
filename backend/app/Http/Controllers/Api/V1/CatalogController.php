<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Career;
use App\Models\Major;
use App\Models\RecommendationRun;
use App\Models\Scholarship;
use App\Models\University;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class CatalogController extends Controller
{
    public function majors(Request $request): JsonResponse
    {
        $user = $request->user();
        $search = trim((string) $request->query('search', ''));
        $category = $request->query('category');
        $field = $request->query('field_of_study');
        $perPage = min(50, max(6, (int) $request->query('per_page', 12)));

        $query = Major::query()
            ->where('is_active', true)
            ->with(['domainProfiles', 'careers:id,title,category'])
            ->withCount(['careers', 'studyPrograms'])
            ->when($search !== '', function ($q) use ($search) {
                $q->where(function ($sub) use ($search) {
                    $sub->where('name', 'like', "%{$search}%")
                        ->orWhere('field_of_study', 'like', "%{$search}%")
                        ->orWhere('short_description', 'like', "%{$search}%");
                });
            })
            ->when($category, fn ($q) => $q->where('category', $category))
            ->when($field, fn ($q) => $q->where('field_of_study', $field))
            ->orderBy('name');

        $paginated = $query->paginate($perPage);

        $savedIds = $user->savedMajors()->pluck('majors.id')->all();

        $latestRun = RecommendationRun::where('user_id', $user->id)
            ->with('items:recommendation_run_id,major_id,final_score,rank')
            ->latest('generated_at')
            ->first();
        $recScoreMap = $latestRun ? $latestRun->items->keyBy('major_id') : collect();

        $items = collect($paginated->items())->map(function (Major $m) use ($savedIds, $recScoreMap) {
            $recItem = $recScoreMap->get($m->id);
            return [
                'id' => $m->id,
                'slug' => $m->slug,
                'name' => $m->name,
                'category' => $m->category,
                'field_of_study' => $m->field_of_study,
                'degree_level' => $m->degree_level,
                'short_description' => $m->short_description,
                'career_outlook' => $m->career_outlook,
                'careers_count' => $m->careers_count,
                'study_programs_count' => $m->study_programs_count,
                'is_favorited' => in_array($m->id, $savedIds, true),
                'recommendation_score' => $recItem?->final_score,
                'recommendation_rank' => $recItem?->rank,
                'riasec_profile' => $m->domainProfiles->where('profile_type', 'riasec')->pluck('target_score', 'domain_code'),
                'academic_profile' => $m->domainProfiles->where('profile_type', 'academic')->pluck('target_score', 'domain_code'),
            ];
        });

        $categories = Major::where('is_active', true)->distinct()->orderBy('category')->pluck('category');
        $fields = Major::where('is_active', true)->distinct()->orderBy('field_of_study')->pluck('field_of_study');

        return response()->json([
            'success' => true,
            'data' => $items,
            'filters' => [
                'categories' => $categories,
                'fields_of_study' => $fields,
            ],
            'meta' => [
                'current_page' => $paginated->currentPage(),
                'last_page' => $paginated->lastPage(),
                'per_page' => $paginated->perPage(),
                'total' => $paginated->total(),
            ],
        ]);
    }

    public function majorDetail(Request $request, int $id): JsonResponse
    {
        $user = $request->user();
        $major = Major::where('is_active', true)
            ->with([
                'domainProfiles',
                'careers' => fn ($q) => $q->where('is_active', true),
                'scholarships' => fn ($q) => $q->whereIn('status', ['open', 'upcoming']),
            ])
            ->withCount(['studyPrograms' => fn ($q) => $q->where('is_active', true)])
            ->findOrFail($id);

        $samplePrograms = $major->studyPrograms()
            ->where('is_active', true)
            ->with('university:id,name,short_name,location_city,location_province,type,official_website')
            ->orderByRaw("CASE WHEN degree_level = 'S1' THEN 1 WHEN degree_level = 'D4' THEN 2 WHEN degree_level = 'D3' THEN 3 ELSE 4 END")
            ->orderBy('id')
            ->limit(40)
            ->get();

        $isFavorited = $user->savedMajors()->where('majors.id', $major->id)->exists();

        return response()->json([
            'success' => true,
            'data' => [
                'id' => $major->id,
                'slug' => $major->slug,
                'name' => $major->name,
                'category' => $major->category,
                'field_of_study' => $major->field_of_study,
                'degree_level' => $major->degree_level,
                'short_description' => $major->short_description,
                'description' => $major->description,
                'core_courses' => $major->core_courses ?? [],
                'required_competencies' => $major->required_competencies ?? [],
                'career_outlook' => $major->career_outlook,
                'is_favorited' => $isFavorited,
                'riasec_profile' => $major->domainProfiles->where('profile_type', 'riasec')->pluck('target_score', 'domain_code'),
                'academic_profile' => $major->domainProfiles->where('profile_type', 'academic')->pluck('target_score', 'domain_code'),
                'careers' => $major->careers,
                'study_programs_total' => $major->study_programs_count,
                'study_programs' => $samplePrograms,
                'scholarships' => $major->scholarships,
            ],
        ]);
    }

    public function careers(Request $request): JsonResponse
    {
        $user = $request->user();
        $search = trim((string) $request->query('search', ''));
        $category = $request->query('category');
        $majorId = $request->query('major_id') ? (int) $request->query('major_id') : null;
        $perPage = min(200, max(6, (int) $request->query('per_page', 18)));

        $paginated = Career::query()
            ->where('is_active', true)
            ->with('majors:id,name,category')
            ->when($search !== '', function ($q) use ($search) {
                $q->where(function ($sub) use ($search) {
                    $sub->where('title', 'like', "%{$search}%")
                        ->orWhere('category', 'like', "%{$search}%")
                        ->orWhere('description', 'like', "%{$search}%")
                        ->orWhereHas('majors', fn ($m) => $m->where('name', 'like', "%{$search}%"));
                });
            })
            ->when($category, fn ($q) => $q->where('category', $category))
            ->when($majorId, fn ($q) => $q->whereHas('majors', fn ($m) => $m->where('majors.id', $majorId)))
            ->orderBy('title')
            ->paginate($perPage);

        $savedIds = $user->savedCareers()->pluck('careers.id')->all();

        $items = collect($paginated->items())->map(static fn (Career $c) => [
            'id' => $c->id,
            'slug' => $c->slug,
            'title' => $c->title,
            'category' => $c->category,
            'description' => $c->description,
            'responsibilities' => $c->responsibilities ?? [],
            'required_skills' => $c->required_skills ?? [],
            'education_requirements' => $c->education_requirements,
            'career_path' => $c->career_path ?? [],
            'growth_outlook' => $c->growth_outlook,
            'is_favorited' => in_array($c->id, $savedIds, true),
            'majors' => $c->majors,
        ]);

        return response()->json([
            'success' => true,
            'data' => $items,
            'filters' => [
                'categories' => Career::where('is_active', true)->distinct()->orderBy('category')->pluck('category'),
                'majors' => Major::where('is_active', true)->orderBy('name')->get(['id', 'name']),
            ],
            'meta' => [
                'current_page' => $paginated->currentPage(),
                'last_page' => $paginated->lastPage(),
                'per_page' => $paginated->perPage(),
                'total' => $paginated->total(),
            ],
        ]);
    }

    public function careerDetail(Request $request, int $id): JsonResponse
    {
        $career = Career::where('is_active', true)
            ->with(['majors' => fn ($q) => $q->where('is_active', true)])
            ->findOrFail($id);

        return response()->json([
            'success' => true,
            'data' => array_merge($career->toArray(), [
                'is_favorited' => $request->user()->savedCareers()->where('careers.id', $career->id)->exists(),
            ]),
        ]);
    }

    public function universities(Request $request): JsonResponse
    {
        $search = trim((string) $request->query('search', ''));
        $province = $request->query('province');
        $type = $request->query('type');
        $degree = $request->query('degree_level');
        $programSearch = trim((string) $request->query('program', ''));
        $sort = (string) $request->query('sort', 'popular');
        $perPage = min(50, max(6, (int) $request->query('per_page', 12)));

        $query = University::query()
            ->where('is_active', true)
            ->withCount(['studyPrograms' => fn ($q) => $q->where('is_active', true)])
            ->when($search !== '', function ($q) use ($search) {
                $q->where(function ($sub) use ($search) {
                    $sub->where('name', 'like', "%{$search}%")
                        ->orWhere('short_name', 'like', "%{$search}%")
                        ->orWhere('location_city', 'like', "%{$search}%")
                        ->orWhere('location_province', 'like', "%{$search}%");
                });
            })
            ->when($province, fn ($q) => $q->where('location_province', $province))
            ->when($type, fn ($q) => $q->where('type', $type))
            ->when($programSearch !== '' || $degree, function ($q) use ($programSearch, $degree) {
                $q->whereHas('studyPrograms', function ($sp) use ($programSearch, $degree) {
                    $sp->where('is_active', true)
                        ->when($programSearch !== '', fn ($s) => $s->where('name', 'like', "%{$programSearch}%"))
                        ->when($degree, fn ($s) => $s->where('degree_level', $degree));
                });
            });

        if ($sort === 'name') {
            $query->orderBy('name');
        } else {
            $query->orderByDesc('study_programs_count')->orderBy('name');
        }

        $paginated = $query->paginate($perPage);

        // Fetch only top 5 preview programs for universities on the current page (keeps payload small & fast)
        $univIds = collect($paginated->items())->pluck('id')->all();
        $previewMap = [];
        if (! empty($univIds)) {
            $programs = \App\Models\StudyProgram::query()
                ->whereIn('university_id', $univIds)
                ->where('is_active', true)
                ->when($programSearch !== '', fn ($s) => $s->where('name', 'like', "%{$programSearch}%"))
                ->when($degree, fn ($s) => $s->where('degree_level', $degree))
                ->orderByRaw("CASE WHEN degree_level = 'S1' THEN 1 WHEN degree_level = 'D4' THEN 2 WHEN degree_level = 'D3' THEN 3 ELSE 4 END")
                ->orderBy('name')
                ->get(['id', 'university_id', 'major_id', 'name', 'degree_level']);

            foreach ($programs as $sp) {
                $uid = $sp->university_id;
                if (! isset($previewMap[$uid])) {
                    $previewMap[$uid] = [];
                }
                if (count($previewMap[$uid]) < 5) {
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
            'filters' => [
                'provinces' => University::where('is_active', true)->distinct()->orderBy('location_province')->pluck('location_province'),
                'types' => University::where('is_active', true)->distinct()->orderBy('type')->pluck('type'),
                'degree_levels' => ['S1', 'D4', 'D3', 'S2', 'S3', 'Profesi', 'Spesialis', 'D2', 'D1'],
            ],
            'meta' => [
                'current_page' => $paginated->currentPage(),
                'last_page' => $paginated->lastPage(),
                'per_page' => $paginated->perPage(),
                'total' => $paginated->total(),
            ],
        ]);
    }

    public function universityDetail(Request $request, int $id): JsonResponse
    {
        $search = trim((string) $request->query('search', ''));
        $degree = $request->query('degree_level');

        $university = University::where('is_active', true)
            ->withCount(['studyPrograms' => fn ($q) => $q->where('is_active', true)])
            ->findOrFail($id);

        $programs = $university->studyPrograms()
            ->where('is_active', true)
            ->with('major:id,name,category')
            ->when($search !== '', fn ($q) => $q->where('name', 'like', "%{$search}%"))
            ->when($degree, fn ($q) => $q->where('degree_level', $degree))
            ->orderByRaw("CASE WHEN degree_level = 'S1' THEN 1 WHEN degree_level = 'D4' THEN 2 WHEN degree_level = 'D3' THEN 3 ELSE 4 END")
            ->orderBy('name')
            ->get();

        $payload = $university->toArray();
        $payload['study_programs'] = $programs;

        return response()->json([
            'success' => true,
            'data' => $payload,
        ]);
    }

    public function universityPrograms(Request $request, int $id): JsonResponse
    {
        $university = University::where('is_active', true)->findOrFail($id);
        $search = trim((string) $request->query('search', ''));

        $programs = $university->studyPrograms()
            ->where('is_active', true)
            ->with('major:id,name,category')
            ->when($search !== '', fn ($q) => $q->where('name', 'like', "%{$search}%"))
            ->orderBy('name')
            ->get();

        return response()->json([
            'success' => true,
            'data' => $programs,
        ]);
    }

    public function scholarships(Request $request): JsonResponse
    {
        $user = $request->user();
        $search = trim((string) $request->query('search', ''));
        $category = $request->query('category');
        $level = $request->query('education_level');
        $status = $request->query('status');
        $perPage = min(50, max(6, (int) $request->query('per_page', 12)));

        $paginated = Scholarship::query()
            ->where('status', '!=', 'archived')
            ->with('majors:id,name')
            ->when($search !== '', function ($q) use ($search) {
                $q->where(function ($sub) use ($search) {
                    $sub->where('name', 'like', "%{$search}%")
                        ->orWhere('provider', 'like', "%{$search}%")
                        ->orWhere('description', 'like', "%{$search}%");
                });
            })
            ->when($category, fn ($q) => $q->where('category', $category))
            ->when($level, fn ($q) => $q->where('education_level', 'like', "%{$level}%"))
            ->when($status, fn ($q) => $q->where('status', $status))
            ->orderByRaw("CASE WHEN status = 'open' THEN 1 WHEN status = 'upcoming' THEN 2 ELSE 3 END")
            ->orderBy('deadline')
            ->paginate($perPage);

        $savedIds = $user->savedScholarships()->pluck('scholarships.id')->all();

        $items = collect($paginated->items())->map(static fn (Scholarship $s) => array_merge($s->toArray(), [
            'is_favorited' => in_array($s->id, $savedIds, true),
        ]));

        return response()->json([
            'success' => true,
            'data' => $items,
            'filters' => [
                'categories' => Scholarship::where('status', '!=', 'archived')->distinct()->orderBy('category')->pluck('category'),
                'education_levels' => Scholarship::where('status', '!=', 'archived')->distinct()->orderBy('education_level')->pluck('education_level'),
            ],
            'meta' => [
                'current_page' => $paginated->currentPage(),
                'last_page' => $paginated->lastPage(),
                'per_page' => $paginated->perPage(),
                'total' => $paginated->total(),
            ],
        ]);
    }

    public function scholarshipDetail(Request $request, int $id): JsonResponse
    {
        $scholarship = Scholarship::where('status', '!=', 'archived')
            ->with('majors:id,name,category')
            ->findOrFail($id);

        return response()->json([
            'success' => true,
            'data' => array_merge($scholarship->toArray(), [
                'is_favorited' => $request->user()->savedScholarships()->where('scholarships.id', $scholarship->id)->exists(),
            ]),
        ]);
    }
}
