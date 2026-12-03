<?php

namespace App\Services;

use App\Models\AssessmentAttempt;
use App\Models\AssessmentResult;
use App\Models\AssessmentResultDetail;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class RiasecScoringService
{
    private const DOMAIN_PROFILES = [
        'R' => [
            'name' => 'Realistic',
            'label' => 'Realistis (Praktis & Teknis)',
            'traits' => 'Menyukai aktivitas konkret, kerja lapangan, peralatan teknis, sistem fisik, dan pemecahan masalah praktis.',
            'environments' => ['Rekayasa & Teknik', 'Laboratorium Praktis', 'Operasional Teknologi', 'Arsitektur & Konstruksi'],
        ],
        'I' => [
            'name' => 'Investigative',
            'label' => 'Investigatif (Analitis & Ilmiah)',
            'traits' => 'Senang menganalisis data, meneliti konsep ilmiah, memecahkan masalah kompleks, dan berpikir logis-sistematis.',
            'environments' => ['Riset & Pengembangan', 'Ilmu Komputer & Data', 'Kedokteran & Sains', 'Analisis Sistem'],
        ],
        'A' => [
            'name' => 'Artistic',
            'label' => 'Artistik (Kreatif & Ekspresif)',
            'traits' => 'Menghargai orisinalitas, estetika, desain visual, komunikasi kreatif, serta kebebasan berekspresi.',
            'environments' => ['Desain & Media Kreatif', 'Produk Digital & UI/UX', 'Komunikasi Visual', 'Seni & Konten'],
        ],
        'S' => [
            'name' => 'Social',
            'label' => 'Sosial (Empatik & Kolaboratif)',
            'traits' => 'Gemar membantu, mengajar, membimbing, berkolaborasi, dan memberi dampak positif bagi masyarakat.',
            'environments' => ['Pendidikan & Pelatihan', 'Psikologi & Konseling', 'Kesehatan Masyarakat', 'Pengembangan SDM'],
        ],
        'E' => [
            'name' => 'Enterprising',
            'label' => 'Enterprising (Kepemimpinan & Strategi)',
            'traits' => 'Berani mengambil inisiatif, memimpin tim, bernegosiasi, mengelola proyek, dan melihat peluang bisnis.',
            'environments' => ['Manajemen & Bisnis', 'Kewirausahaan', 'Pemasaran Strategis', 'Hukum & Kebijakan'],
        ],
        'C' => [
            'name' => 'Conventional',
            'label' => 'Konvensional (Terstruktur & Teliti)',
            'traits' => 'Rapi, teliti terhadap detail, nyaman dengan sistem terstruktur, data terorganisasi, dan standar operasional.',
            'environments' => ['Keuangan & Akuntansi', 'Sistem Informasi Manajemen', 'Audit & Kepatuhan', 'Administrasi Data'],
        ],
    ];

    public function evaluate(AssessmentAttempt $attempt): AssessmentResult
    {
        return DB::transaction(function () use ($attempt): AssessmentResult {
            $lockedAttempt = AssessmentAttempt::whereKey($attempt->id)
                ->lockForUpdate()
                ->with(['assessment.domains', 'assessment.questions.domain', 'answers'])
                ->firstOrFail();

            if ($lockedAttempt->status === AssessmentAttempt::STATUS_COMPLETED && $lockedAttempt->result) {
                throw ValidationException::withMessages([
                    'attempt' => ['Percobaan tes ini sudah dikirimkan sebelumnya.'],
                ]);
            }

            $activeQuestions = $lockedAttempt->assessment->questions
                ->where('is_active', true)
                ->values();

            $answersByQuestion = $lockedAttempt->answers->keyBy('question_id');

            if ($answersByQuestion->count() < $activeQuestions->count()) {
                $missing = $activeQuestions->count() - $answersByQuestion->count();
                throw ValidationException::withMessages([
                    'answers' => ["Masih terdapat {$missing} pertanyaan yang belum dijawab. Lengkapi seluruh pertanyaan sebelum mengirim."],
                ]);
            }

            $domainStats = [];
            foreach ($lockedAttempt->assessment->domains as $domain) {
                $domainStats[$domain->code] = [
                    'domain_id' => $domain->id,
                    'domain_code' => $domain->code,
                    'domain_name' => $domain->name,
                    'raw_score' => 0.0,
                    'min_score' => 0.0,
                    'max_score' => 0.0,
                ];
            }

            foreach ($activeQuestions as $question) {
                $answer = $answersByQuestion->get($question->id);
                $likertValue = (int) ($answer?->likert_value ?? 0);

                if ($likertValue < 1 || $likertValue > 5) {
                    throw ValidationException::withMessages([
                        'answers' => ['Semua jawaban RIASEC harus berada pada skala Likert 1 hingga 5.'],
                    ]);
                }

                $effectiveValue = $question->is_reversed ? (6 - $likertValue) : $likertValue;
                $weight = max(0.1, (float) $question->weight);
                $earned = round($effectiveValue * $weight, 2);

                $answer->update([
                    'earned_score' => $earned,
                ]);

                $domainCode = $question->domain->code;
                if (! isset($domainStats[$domainCode])) {
                    $domainStats[$domainCode] = [
                        'domain_id' => $question->domain->id,
                        'domain_code' => $domainCode,
                        'domain_name' => $question->domain->name,
                        'raw_score' => 0.0,
                        'min_score' => 0.0,
                        'max_score' => 0.0,
                    ];
                }

                $domainStats[$domainCode]['raw_score'] += $earned;
                $domainStats[$domainCode]['min_score'] += 1.0 * $weight;
                $domainStats[$domainCode]['max_score'] += 5.0 * $weight;
            }

            $scoredDomains = [];
            foreach ($domainStats as $code => $stat) {
                $range = $stat['max_score'] - $stat['min_score'];
                $normalized = $range > 0
                    ? round((($stat['raw_score'] - $stat['min_score']) / $range) * 100, 2)
                    : 0.0;

                $profileInfo = self::DOMAIN_PROFILES[$code] ?? [
                    'name' => $stat['domain_name'],
                    'label' => $stat['domain_name'],
                    'traits' => 'Dimensi minat RIASEC.',
                    'environments' => [],
                ];

                $scoredDomains[] = [
                    'domain_id' => $stat['domain_id'],
                    'domain_code' => $code,
                    'domain_name' => $stat['domain_name'],
                    'raw_score' => round($stat['raw_score'], 2),
                    'max_score' => round($stat['max_score'], 2),
                    'normalized_score' => max(0.0, min(100.0, $normalized)),
                    'interpretation' => $profileInfo['traits'],
                    'environments' => $profileInfo['environments'],
                ];
            }

            usort($scoredDomains, static function (array $a, array $b): int {
                $cmp = $b['normalized_score'] <=> $a['normalized_score'];
                return $cmp !== 0 ? $cmp : strcmp($a['domain_code'], $b['domain_code']);
            });

            $topThree = array_slice($scoredDomains, 0, 3);
            $riasecCode = implode('', array_map(static fn (array $d) => $d['domain_code'], $topThree));
            $overallScore = count($topThree) > 0
                ? round(array_sum(array_column($topThree, 'normalized_score')) / count($topThree), 2)
                : 0.0;

            $recommendedEnvironments = [];
            foreach ($topThree as $d) {
                foreach ($d['environments'] as $env) {
                    if (! in_array($env, $recommendedEnvironments, true)) {
                        $recommendedEnvironments[] = $env;
                    }
                }
            }

            $topLabels = array_map(
                static fn (array $d) => "{$d['domain_name']} ({$d['domain_code']}: {$d['normalized_score']}%)",
                $topThree
            );

            $summary = "Profil minat dominan Anda adalah kode RIASEC {$riasecCode}, dipimpin oleh "
                .implode(', ', $topLabels)
                .'. Profil ini menunjukkan kecenderungan kuat pada lingkungan belajar dan karier yang selaras dengan ketiga dimensi tersebut.';

            $result = AssessmentResult::create([
                'attempt_id' => $lockedAttempt->id,
                'user_id' => $lockedAttempt->user_id,
                'assessment_id' => $lockedAttempt->assessment_id,
                'assessment_type' => $lockedAttempt->assessment_type,
                'assessment_version' => $lockedAttempt->assessment_version,
                'overall_score' => $overallScore,
                'riasec_code' => $riasecCode,
                'top_domains' => array_map(static fn (array $d) => [
                    'code' => $d['domain_code'],
                    'name' => $d['domain_name'],
                    'score' => $d['normalized_score'],
                ], $topThree),
                'summary' => $summary,
                'interpretation' => [
                    'riasec_code' => $riasecCode,
                    'primary_characteristics' => array_map(
                        static fn (array $d) => [
                            'code' => $d['domain_code'],
                            'name' => $d['domain_name'],
                            'description' => $d['interpretation'],
                        ],
                        $topThree
                    ),
                    'recommended_environments' => array_slice($recommendedEnvironments, 0, 6),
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
