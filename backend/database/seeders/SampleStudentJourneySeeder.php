<?php

namespace Database\Seeders;

use App\Models\Assessment;
use App\Models\AssessmentAnswer;
use App\Models\AssessmentAttempt;
use App\Models\Career;
use App\Models\CareerPlan;
use App\Models\CareerPlanTask;
use App\Models\Major;
use App\Models\Scholarship;
use App\Models\User;
use App\Services\AcademicScoringService;
use App\Services\AuditLogService;
use App\Services\RecommendationService;
use App\Services\RiasecScoringService;
use Illuminate\Database\Seeder;

class SampleStudentJourneySeeder extends Seeder
{
    public function run(): void
    {
        $budi = User::where('email', 'budi.santoso@student.majorfit.id')->first();
        $admin = User::where('role', User::ROLE_ADMIN)->first();
        if (! $budi) {
            return;
        }

        // Only run once if Budi has no completed attempts yet
        if ($budi->assessmentAttempts()->count() === 0) {
            $riasec = Assessment::where('type', Assessment::TYPE_RIASEC)->where('is_active', true)->with('questions.domain')->first();
            $academic = Assessment::where('type', Assessment::TYPE_ACADEMIC)->where('is_active', true)->with('questions.domain', 'questions.options')->first();

            if ($riasec) {
                $attempt = AssessmentAttempt::create([
                    'user_id' => $budi->id,
                    'assessment_id' => $riasec->id,
                    'assessment_type' => Assessment::TYPE_RIASEC,
                    'assessment_version' => $riasec->version,
                    'status' => AssessmentAttempt::STATUS_IN_PROGRESS,
                    'started_at' => now()->subDays(2),
                    'last_saved_at' => now()->subDays(2),
                ]);

                // Authentic Investigative + Realistic + Conventional profile for Budi
                $targetLikert = ['I' => 5, 'R' => 4, 'C' => 4, 'E' => 3, 'A' => 3, 'S' => 2];
                foreach ($riasec->questions as $q) {
                    $code = $q->domain->code;
                    $baseVal = $targetLikert[$code] ?? 3;
                    $submitted = $q->is_reversed ? (6 - $baseVal) : $baseVal;

                    AssessmentAnswer::create([
                        'attempt_id' => $attempt->id,
                        'question_id' => $q->id,
                        'likert_value' => $submitted,
                    ]);
                }

                app(RiasecScoringService::class)->evaluate($attempt);
            }

            if ($academic) {
                $attempt = AssessmentAttempt::create([
                    'user_id' => $budi->id,
                    'assessment_id' => $academic->id,
                    'assessment_type' => Assessment::TYPE_ACADEMIC,
                    'assessment_version' => $academic->version,
                    'status' => AssessmentAttempt::STATUS_IN_PROGRESS,
                    'started_at' => now()->subDay(),
                    'expires_at' => now()->subDay()->addMinutes(30),
                    'last_saved_at' => now()->subDay(),
                ]);

                // Budi excels in LOG (5/5), NUM (4/5), SPA (4/5), VER (3/5)
                $correctTargets = ['LOG' => 5, 'NUM' => 4, 'SPA' => 4, 'VER' => 3];
                $counts = ['LOG' => 0, 'NUM' => 0, 'SPA' => 0, 'VER' => 0];

                foreach ($academic->questions as $q) {
                    $code = $q->domain->code;
                    $shouldBeCorrect = ($counts[$code] ?? 0) < ($correctTargets[$code] ?? 3);
                    $counts[$code] = ($counts[$code] ?? 0) + 1;

                    $option = $shouldBeCorrect
                        ? $q->options->firstWhere('is_correct', true)
                        : $q->options->firstWhere('is_correct', false);

                    if ($option) {
                        AssessmentAnswer::create([
                            'attempt_id' => $attempt->id,
                            'question_id' => $q->id,
                            'option_id' => $option->id,
                        ]);
                    }
                }

                app(AcademicScoringService::class)->evaluate($attempt);
            }

            // Generate genuine combined recommendation via RecommendationService
            app(RecommendationService::class)->generateForStudent($budi);
        }

        // Seed favorites & career plan for Budi
        $ti = Major::where('slug', 'teknik-informatika')->first();
        $si = Major::where('slug', 'sistem-informasi')->first();
        $se = Career::where('slug', 'software-engineer')->first();
        $da = Career::where('slug', 'data-analyst')->first();
        $kip = Scholarship::where('slug', 'kip-kuliah')->first();
        $bim = Scholarship::where('slug', 'beasiswa-indonesia-maju')->first();

        if ($ti && $si) {
            $budi->savedMajors()->syncWithoutDetaching([$ti->id, $si->id]);
        }
        if ($se && $da) {
            $budi->savedCareers()->syncWithoutDetaching([$se->id, $da->id]);
        }
        if ($kip && $bim) {
            $budi->savedScholarships()->syncWithoutDetaching([$kip->id, $bim->id]);
        }

        if ($budi->careerPlans()->count() === 0) {
            $plan = CareerPlan::create([
                'user_id' => $budi->id,
                'title' => 'Persiapan Masuk Jurusan Teknik Informatika 2027',
                'plan_type' => 'education',
                'target_major_id' => $ti?->id,
                'target_career_id' => $se?->id,
                'target_date' => '2027-06-30',
                'description' => 'Rencana terstruktur untuk meningkatkan skor literasi numerik, memilih kampus tujuan, dan menyiapkan portofolio pemrograman.',
                'status' => 'active',
            ]);

            $tasks = [
                ['Menyelesaikan Tes Minat RIASEC & Akademik MajorFit', 'Evaluasi kekuatan logika dan minat investigatif', now()->subDay()->format('Y-m-d'), 'high', 'done', 1],
                ['Membandingkan kurikulum Teknik Informatika UI, ITB, dan ITS', 'Catat mata kuliah inti dan jalur masuk resmi masing-masing PTN', now()->addDays(7)->format('Y-m-d'), 'high', 'in_progress', 2],
                ['Latihan rutin soal Penalaran Kuantitatif & Logika (3x/pekan)', 'Target peningkatan konsistensi skor numerik minimal 85', now()->addDays(21)->format('Y-m-d'), 'medium', 'todo', 3],
                ['Memeriksa syarat dan jadwal Beasiswa Indonesia Maju & BCA PPTI', 'Siapkan rapor semester 1–5 dan sertifikat lomba', now()->addDays(30)->format('Y-m-d'), 'medium', 'todo', 4],
            ];

            foreach ($tasks as [$title, $notes, $due, $priority, $status, $order]) {
                CareerPlanTask::create([
                    'career_plan_id' => $plan->id,
                    'title' => $title,
                    'notes' => $notes,
                    'due_date' => $due,
                    'priority' => $priority,
                    'status' => $status,
                    'sort_order' => $order,
                ]);
            }
        }

        if ($admin && \App\Models\AdminAuditLog::count() === 0) {
            app(AuditLogService::class)->log(
                $admin,
                'system.initialized',
                'RecommendationConfig',
                1,
                'Inisialisasi awal katalog MajorFit, instrumen tes RIASEC v1, tes akademik v1, dan konfigurasi rekomendasi v1 (70/30).',
                null,
                ['interest_weight' => 70, 'academic_weight' => 30]
            );
        }
    }
}
