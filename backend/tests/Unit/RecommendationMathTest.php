<?php

namespace Tests\Unit;

use App\Services\RecommendationService;
use Illuminate\Support\Collection;
use PHPUnit\Framework\TestCase;

class RecommendationMathTest extends TestCase
{
    public function test_cosine_similarity_returns_100_for_identical_vectors(): void
    {
        $service = new RecommendationService();
        $vec = ['R' => 80, 'I' => 95, 'A' => 40, 'S' => 30, 'E' => 50, 'C' => 70];

        $this->assertEquals(100.0, $service->calculateCosineSimilarity($vec, $vec));
    }

    public function test_cosine_similarity_handles_zero_vector_safely(): void
    {
        $service = new RecommendationService();
        $zero = ['R' => 0, 'I' => 0, 'A' => 0, 'S' => 0, 'E' => 0, 'C' => 0];
        $major = ['R' => 50, 'I' => 90, 'A' => 40, 'S' => 30, 'E' => 50, 'C' => 70];

        $this->assertEquals(0.0, $service->calculateCosineSimilarity($zero, $major));
    }

    public function test_academic_fit_caps_domain_attainment_at_100(): void
    {
        $service = new RecommendationService();
        $student = ['NUM' => 100, 'VER' => 80, 'LOG' => 50, 'SPA' => 80];
        $profiles = new Collection([
            'NUM' => (object) ['target_score' => 80, 'weight' => 1.0],
            'VER' => (object) ['target_score' => 80, 'weight' => 1.0],
            'LOG' => (object) ['target_score' => 100, 'weight' => 1.0],
            'SPA' => (object) ['target_score' => 80, 'weight' => 1.0],
        ]);

        // NUM: min(100, 125)=100, VER: 100, LOG: 50, SPA: 100 -> average = 87.5
        $this->assertEquals(87.5, $service->calculateAcademicFit($student, $profiles));
    }
}
