<?php

namespace App\Services;

use App\Models\AssessmentAttempt;
use App\Models\AssessmentResult;
use App\Models\AssessmentResultDetail;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class AcademicScoringService
{
    private const DOMAIN_DESCRIPTIONS = [
        'NUM' => [
            'strong' => 'Kemampuan numerik dan kuantitatif Anda kuat; sangat mendukung bidang analisis data, sains, teknik, dan keuangan.',
            'moderate' => 'Kemampuan numerik Anda berada pada tingkat cukup baik dan dapat terus diasah melalui latihan pemecahan soal terapan.',
            'improve' => 'Kemampuan numerik perlu ditingkatkan melalui latihan rutin aritmetika, aljabar, dan interpretasi grafik/tabel.',
        ],
        'VER' => [
            'strong' => 'Kemampuan verbal dan pemahaman bacaan Anda sangat baik; mendukung bidang komunikasi, hukum, psikologi, dan manajemen.',
            'moderate' => 'Kemampuan verbal Anda cukup seimbang dalam memahami argumen tertulis dan analogi bahasa.',
            'improve' => 'Perbanyak latihan membaca analitis, pemahaman kosakata akademik, dan penalaran teks.',
        ],
        'LOG' => [
            'strong' => 'Penalaran logika dan pemecahan masalah sistematis Anda menonjol; modal penting untuk pemrograman, riset, dan strategi.',
            'moderate' => 'Penalaran logika Anda cukup baik untuk mengidentifikasi pola dan menarik kesimpulan dasar.',
            'improve' => 'Latih penalaran deduktif, silogisme, dan analisis pola langkah demi langkah secara berkala.',
        ],
        'SPA' => [
            'strong' => 'Kemampuan spasial dan visualisasi ruang Anda kuat; sangat relevan untuk arsitektur, desain, teknik, dan pemodelan.',
            'moderate' => 'Kemampuan spasial Anda berada pada level memadai untuk memahami hubungan bentuk dan ruang.',
            'improve' => 'Tingkatkan ketajaman visual-spasial melalui latihan rotasi bentuk, diagram, dan pemetaan visual.',
        ],
    ];

    public function evaluate(AssessmentAttempt $attempt): AssessmentResult
    {
        return DB::transaction(function () use ($attempt): AssessmentResult {
            $lockedAttempt = AssessmentAttempt::whereKey($attempt->id)
                ->lockForUpdate()
                ->with(['assessment.domains', 'assessment.questions.domain', 'assessment.questions.options', 'answers'])
                ->firstOrFail();

            if ($lockedAttempt->status === AssessmentAttempt::STATUS_COMPLETED && $lockedAttempt->result) {
                throw ValidationException::withMessages([
                    'attempt' => ['Percobaan tes akademik ini sudah dikirimkan sebelumnya.'],
                ]);
            }

            $activeQuestions = $lockedAttempt->assessment->questions
                ->where('is_active', true)
                ->values();

            $answersByQuestion = $lockedAttempt->answers->keyBy('question_id');

            $domainStats = [];
            foreach ($lockedAttempt->assessment->domains as $domain) {
                $domainStats[$domain->code] = [
                    'domain_id' => $domain->id,
                    'domain_code' => $domain->code,
                    'domain_name' => $domain->name,
                    'raw_score' => 0.0,
                    'max_score' => 0.0,
                    'correct_count' => 0,
                    'total_count' => 0,
                ];
            }

            $totalEarned = 0.0;
            $totalMax = 0.0;
            $totalCorrect = 0;

            foreach ($activeQuestions as $question) {
                $weight = max(0.1, (float) $question->weight);
                $domainCode = $question->domain->code;

                if (! isset($domainStats[$domainCode])) {
                    $domainStats[$domainCode] = [
                        'domain_id' => $question->domain->id,
                        'domain_code' => $domainCode,
                        'domain_name' => $question->domain->name,
                        'raw_score' => 0.0,
                        'max_score' => 0.0,
                        'correct_count' => 0,
                        'total_count' => 0,
                    ];
                }

                $domainStats[$domainCode]['max_score'] += $weight;
                $domainStats[$domainCode]['total_count']++;
                $totalMax += $weight;

                $answer = $answersByQuestion->get($question->id);
                $isCorrect = false;
                $earned = 0.0;

                if ($answer && $answer->option_id) {
                    $selectedOption = $question->options->firstWhere('id', $answer->option_id);
                    if ($selectedOption && (bool) $selectedOption->is_correct) {
                        $isCorrect = true;
                        $earned = $weight;
                        $totalCorrect++;
                        $domainStats[$domainCode]['correct_count']++;
                    }

                    $answer->update([
                        'is_correct' => $isCorrect,
                        'earned_score' => round($earned, 2),
                    ]);
                }

                $domainStats[$domainCode]['raw_score'] += $earned;
                $totalEarned += $earned;
            }

            $overallScore = $totalMax > 0 ? round(($totalEarned / $totalMax) * 100, 2) : 0.0;

            $scoredDomains = [];
            foreach ($domainStats as $code => $stat) {
                $normalized = $stat['max_score'] > 0
                    ? round(($stat['raw_score'] / $stat['max_score']) * 100, 2)
                    : 0.0;

                $level = $normalized >= 75 ? 'strong' : ($normalized >= 50 ? 'moderate' : 'improve');
                $descSet = self::DOMAIN_DESCRIPTIONS[$code] ?? [
                    'strong' => 'Kategori kemampuan ini merupakan keunggulan Anda.',
                    'moderate' => 'Kategori kemampuan ini berada pada level cukup baik.',
                    'improve' => 'Kategori kemampuan ini disarankan untuk ditingkatkan.',
                ];

                $scoredDomains[] = [
                    'domain_id' => $stat['domain_id'],
                    'domain_code' => $code,
                    'domain_name' => $stat['domain_name'],
                    'raw_score' => round($stat['raw_score'], 2),
                    'max_score' => round($stat['max_score'], 2),
                    'normalized_score' => $normalized,
                    'correct_count' => $stat['correct_count'],
                    'total_count' => $stat['total_count'],
                    'level' => $level,
                    'interpretation' => $descSet[$level],
                ];
            }

            usort($scoredDomains, static function (array $a, array $b): int {
                $cmp = $b['normalized_score'] <=> $a['normalized_score'];
                return $cmp !== 0 ? $cmp : strcmp($a['domain_code'], $b['domain_code']);
            });

            $strongDomains = array_values(array_filter(
                $scoredDomains,
                static fn (array $d) => $d['normalized_score'] >= 70
            ));
            if (empty($strongDomains) && ! empty($scoredDomains)) {
                $strongDomains = [$scoredDomains[0]];
            }

            $improvementDomains = array_values(array_filter(
                $scoredDomains,
                static fn (array $d) => $d['normalized_score'] < 70
            ));
            if (empty($improvementDomains) && count($scoredDomains) > 1) {
                $improvementDomains = [end($scoredDomains)];
            }

            $overallCategory = match (true) {
                $overallScore >= 85 => 'Sangat Baik',
                $overallScore >= 70 => 'Baik',
                $overallScore >= 55 => 'Cukup',
                default => 'Perlu Penguatan Dasar',
            };

            $topDomain = $scoredDomains[0] ?? null;
            $summary = "Skor keseluruhan kemampuan akademik Anda adalah {$overallScore} ({$overallCategory}) dengan {$totalCorrect} dari {$activeQuestions->count()} jawaban benar."
                .($topDomain ? " Kategori terkuat Anda saat ini adalah {$topDomain['domain_name']} ({$topDomain['normalized_score']})." : '');

            $result = AssessmentResult::create([
                'attempt_id' => $lockedAttempt->id,
                'user_id' => $lockedAttempt->user_id,
                'assessment_id' => $lockedAttempt->assessment_id,
                'assessment_type' => $lockedAttempt->assessment_type,
                'assessment_version' => $lockedAttempt->assessment_version,
                'overall_score' => $overallScore,
                'riasec_code' => null,
                'top_domains' => array_map(static fn (array $d) => [
                    'code' => $d['domain_code'],
                    'name' => $d['domain_name'],
                    'score' => $d['normalized_score'],
                ], array_slice($scoredDomains, 0, 2)),
                'summary' => $summary,
                'interpretation' => [
                    'category' => $overallCategory,
                    'total_questions' => $activeQuestions->count(),
                    'total_correct' => $totalCorrect,
                    'strong_areas' => array_map(static fn (array $d) => [
                        'code' => $d['domain_code'],
                        'name' => $d['domain_name'],
                        'score' => $d['normalized_score'],
                        'note' => $d['interpretation'],
                    ], $strongDomains),
                    'improvement_areas' => array_map(static fn (array $d) => [
                        'code' => $d['domain_code'],
                        'name' => $d['domain_name'],
                        'score' => $d['normalized_score'],
                        'note' => $d['interpretation'],
                    ], $improvementDomains),
                ],
                'calculated_at' => now(),
            ]);

            foreach ($scoredDomains as $index => $domainRow) {
                AssessmentResultDetail::create([
                    'result_id' => $result->id,
                    'domain_id' => $domainRow['domain_id'],
                    'domain_code' => $domainRow['domain_code'],
                    'domain_name' => $domainRow['domain_name'],
                    'raw_score' => $domainRow['raw_score'],
                    'max_score' => $domainRow['max_score'],
                    'normalized_score' => $domainRow['normalized_score'],
                    'rank' => $index + 1,
                    'interpretation' => $domainRow['interpretation'],
                ]);
            }

            $lockedAttempt->update([
                'status' => AssessmentAttempt::STATUS_COMPLETED,
                'completed_at' => now(),
                'last_saved_at' => now(),
            ]);

            return $result->load('details');
        });
    }
}
