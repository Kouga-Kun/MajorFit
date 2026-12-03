<?php

namespace App\Services;

use App\Models\Assessment;
use App\Models\AssessmentResult;
use App\Models\Major;
use App\Models\RecommendationConfig;
use App\Models\RecommendationItem;
use App\Models\RecommendationRun;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class RecommendationService
{
    private const RIASEC_ORDER = ['R', 'I', 'A', 'S', 'E', 'C'];
    private const ACADEMIC_ORDER = ['NUM', 'VER', 'LOG', 'SPA'];

    private const DOMAIN_LABELS = [
        'R' => 'Realistic',
        'I' => 'Investigative',
        'A' => 'Artistic',
        'S' => 'Social',
        'E' => 'Enterprising',
        'C' => 'Conventional',
        'NUM' => 'Numerik',
        'VER' => 'Verbal',
        'LOG' => 'Logika',
        'SPA' => 'Spasial',
    ];

    public function generateForStudent(User $student): RecommendationRun
    {
        $latestRiasec = AssessmentResult::where('user_id', $student->id)
            ->where('assessment_type', Assessment::TYPE_RIASEC)
            ->with('details')
            ->latest('calculated_at')
            ->first();

        $latestAcademic = AssessmentResult::where('user_id', $student->id)
            ->where('assessment_type', Assessment::TYPE_ACADEMIC)
            ->with('details')
            ->latest('calculated_at')
            ->first();

        $missing = [];
        if (! $latestRiasec) {
            $missing[] = 'Tes Minat RIASEC';
        }
        if (! $latestAcademic) {
            $missing[] = 'Tes Kemampuan Akademik';
        }

        if (! empty($missing)) {
            throw ValidationException::withMessages([
                'assessments' => [
                    'Rekomendasi gabungan belum dapat dibuat. Silakan selesaikan terlebih dahulu: '.implode(' dan ', $missing).'.',
                ],
                'missing_tests' => $missing,
            ]);
        }

        $config = RecommendationConfig::where('is_active', true)->latest('version')->first();
        if (! $config) {
            $config = RecommendationConfig::create([
                'version' => 1,
                'interest_weight' => 70.00,
                'academic_weight' => 30.00,
                'algorithm_name' => 'majorfit_cosine_attainment_v1',
                'notes' => 'Konfigurasi default MajorFit (70% Minat RIASEC, 30% Kemampuan Akademik)',
                'is_active' => true,
            ]);
        }

        $majors = Major::where('is_active', true)
            ->with(['domainProfiles', 'careers:id,slug,title,category'])
            ->get();

        if ($majors->isEmpty()) {
            throw ValidationException::withMessages([
                'majors' => ['Belum ada data jurusan aktif untuk dihitung rekomendasinya.'],
            ]);
        }

        $studentRiasec = [];
        foreach (self::RIASEC_ORDER as $code) {
            $detail = $latestRiasec->details->firstWhere('domain_code', $code);
            $studentRiasec[$code] = (float) ($detail?->normalized_score ?? 0.0);
        }

        $studentAcademic = [];
        foreach (self::ACADEMIC_ORDER as $code) {
            $detail = $latestAcademic->details->firstWhere('domain_code', $code);
            $studentAcademic[$code] = (float) ($detail?->normalized_score ?? 0.0);
        }

        $interestWeight = (float) $config->interest_weight;
        $academicWeight = (float) $config->academic_weight;

        $scoredItems = [];
        foreach ($majors as $major) {
            $riasecProfiles = $major->domainProfiles->where('profile_type', 'riasec')->keyBy('domain_code');
            $academicProfiles = $major->domainProfiles->where('profile_type', 'academic')->keyBy('domain_code');

            $majorRiasec = [];
            foreach (self::RIASEC_ORDER as $code) {
                $majorRiasec[$code] = (float) ($riasecProfiles->get($code)?->target_score ?? 50.0);
            }

            $interestFit = $this->calculateCosineSimilarity($studentRiasec, $majorRiasec);

            $academicFit = $this->calculateAcademicFit($studentAcademic, $academicProfiles);

            $finalScore = round(
                (($interestWeight / 100.0) * $interestFit) + (($academicWeight / 100.0) * $academicFit),
                2
            );

            [$reasonSummary, $strengths, $improvements] = $this->buildExplanation(
                $major,
                $studentRiasec,
                $majorRiasec,
                $studentAcademic,
                $academicProfiles,
                $interestFit,
                $academicFit,
                $finalScore
            );

            $scoredItems[] = [
                'major' => $major,
                'interest_fit_score' => $interestFit,
                'academic_fit_score' => $academicFit,
                'final_score' => $finalScore,
                'reason_summary' => $reasonSummary,
                'supporting_strengths' => $strengths,
                'improvement_areas' => $improvements,
            ];
        }

        usort($scoredItems, static function (array $a, array $b): int {
            $cmp = $b['final_score'] <=> $a['final_score'];
            if ($cmp !== 0) {
                return $cmp;
            }
            $cmpInt = $b['interest_fit_score'] <=> $a['interest_fit_score'];
            return $cmpInt !== 0 ? $cmpInt : strcmp($a['major']->name, $b['major']->name);
        });

        return DB::transaction(function () use ($student, $latestRiasec, $latestAcademic, $config, $interestWeight, $academicWeight, $scoredItems): RecommendationRun {
            $run = RecommendationRun::create([
                'user_id' => $student->id,
                'riasec_result_id' => $latestRiasec->id,
                'academic_result_id' => $latestAcademic->id,
                'config_id' => $config->id,
                'algorithm_version' => $config->version,
                'interest_weight' => $interestWeight,
                'academic_weight' => $academicWeight,
                'config_snapshot' => [
                    'algorithm_name' => $config->algorithm_name,
                    'version' => $config->version,
                    'interest_weight' => $interestWeight,
                    'academic_weight' => $academicWeight,
                    'riasec_code' => $latestRiasec->riasec_code,
                    'riasec_assessment_version' => $latestRiasec->assessment_version,
                    'academic_overall_score' => $latestAcademic->overall_score,
                    'academic_assessment_version' => $latestAcademic->assessment_version,
                    'index_label' => 'Indeks Kecocokan MajorFit (Compatibility Index)',
                ],
                'generated_at' => now(),
            ]);

            foreach ($scoredItems as $idx => $item) {
                /** @var Major $major */
                $major = $item['major'];
                RecommendationItem::create([
                    'recommendation_run_id' => $run->id,
                    'major_id' => $major->id,
                    'rank' => $idx + 1,
                    'interest_fit_score' => $item['interest_fit_score'],
                    'academic_fit_score' => $item['academic_fit_score'],
                    'final_score' => $item['final_score'],
                    'reason_summary' => $item['reason_summary'],
                    'supporting_strengths' => $item['supporting_strengths'],
                    'improvement_areas' => $item['improvement_areas'],
                    'major_snapshot' => [
                        'id' => $major->id,
                        'slug' => $major->slug,
                        'name' => $major->name,
                        'category' => $major->category,
                        'field_of_study' => $major->field_of_study,
                        'degree_level' => $major->degree_level,
                        'short_description' => $major->short_description,
                        'career_outlook' => $major->career_outlook,
                    ],
                ]);
            }

            return $run->load([
                'riasecResult.details',
                'academicResult.details',
                'items.major.careers',
            ]);
        });
    }

    public function calculateCosineSimilarity(array $studentVec, array $majorVec): float
    {
        $dot = 0.0;
        $normStudent = 0.0;
        $normMajor = 0.0;

        foreach (self::RIASEC_ORDER as $code) {
            $s = (float) ($studentVec[$code] ?? 0.0);
            $m = (float) ($majorVec[$code] ?? 0.0);
            $dot += $s * $m;
            $normStudent += $s * $s;
            $normMajor += $m * $m;
        }

        if ($normStudent <= 0.0 || $normMajor <= 0.0) {
            return 0.0;
        }

        $cosine = $dot / (sqrt($normStudent) * sqrt($normMajor));
        return round(max(0.0, min(1.0, $cosine)) * 100.0, 2);
    }

    public function calculateAcademicFit(array $studentAcademic, $academicProfiles): float
    {
        $weightedSum = 0.0;
        $totalWeight = 0.0;

        foreach (self::ACADEMIC_ORDER as $code) {
            $profile = $academicProfiles->get($code);
            $target = max(1.0, (float) ($profile?->target_score ?? 65.0));
            $weight = max(0.1, (float) ($profile?->weight ?? 1.0));
            $studentScore = max(0.0, (float) ($studentAcademic[$code] ?? 0.0));

            $attainment = min(100.0, ($studentScore / $target) * 100.0);
            $weightedSum += $attainment * $weight;
            $totalWeight += $weight;
        }

        if ($totalWeight <= 0.0) {
            return 0.0;
        }

        return round($weightedSum / $totalWeight, 2);
    }

    private function buildExplanation(
        Major $major,
        array $studentRiasec,
        array $majorRiasec,
        array $studentAcademic,
        $academicProfiles,
        float $interestFit,
        float $academicFit,
        float $finalScore
    ): array {
        $strengths = [];
        $improvements = [];

        // Find strongest shared RIASEC alignments
        $riasecAlignments = [];
        foreach (self::RIASEC_ORDER as $code) {
            if ($majorRiasec[$code] >= 65 && $studentRiasec[$code] >= 60) {
                $riasecAlignments[$code] = ($studentRiasec[$code] + $majorRiasec[$code]) / 2;
            }
        }
        arsort($riasecAlignments);
        foreach (array_slice(array_keys($riasecAlignments), 0, 2) as $code) {
            $label = self::DOMAIN_LABELS[$code] ?? $code;
            $strengths[] = "Minat {$label} ({$studentRiasec[$code]}%) selaras dengan karakteristik jurusan {$major->name}.";
        }

        // Academic strengths & improvement areas
        foreach (self::ACADEMIC_ORDER as $code) {
            $profile = $academicProfiles->get($code);
            $target = (float) ($profile?->target_score ?? 65.0);
            $score = (float) ($studentAcademic[$code] ?? 0.0);
            $label = self::DOMAIN_LABELS[$code] ?? $code;

            if ($score >= $target) {
                $strengths[] = "Kemampuan {$label} ({$score}) telah memenuhi kebutuhan target jurusan ({$target}).";
            } elseif ($target - $score >= 10) {
                $improvements[] = "Perlu penguatan pada kemampuan {$label} (skor Anda {$score}, target jurusan {$target}).";
            }
        }

        if (empty($strengths)) {
            $topStudentCode = array_keys($studentRiasec, max($studentRiasec))[0] ?? 'I';
            $strengths[] = 'Profil minat '.(self::DOMAIN_LABELS[$topStudentCode] ?? $topStudentCode).' menjadi modal eksplorasi awal pada bidang ini.';
        }

        if (empty($improvements)) {
            $improvements[] = 'Pertahankan konsistensi belajar dan eksplorasi mata kuliah pengantar jurusan ini.';
        }

        $reason = "Jurusan {$major->name} memperoleh Indeks Kecocokan MajorFit sebesar {$finalScore}% "
            ."(Kecocokan Minat {$interestFit}% dan Kecocokan Akademik {$academicFit}%). "
            .$strengths[0];

        return [$reason, array_slice($strengths, 0, 4), array_slice($improvements, 0, 3)];
    }
}
