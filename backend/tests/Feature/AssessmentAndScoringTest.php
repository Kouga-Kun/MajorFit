<?php

namespace Tests\Feature;

use App\Models\Assessment;
use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AssessmentAndScoringTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
    }

    public function test_academic_questions_never_expose_answer_keys_to_students(): void
    {
        $student = User::where('email', 'siti.rahma@student.majorfit.id')->firstOrFail();
        $academic = Assessment::where('type', Assessment::TYPE_ACADEMIC)->firstOrFail();

        $response = $this->actingAs($student, 'sanctum')
            ->getJson("/api/v1/assessments/{$academic->id}/questions")
            ->assertOk();

        $questions = $response->json('data.questions');
        $this->assertNotEmpty($questions);

        foreach ($questions as $q) {
            $this->assertArrayNotHasKey('is_reversed', $q);
            foreach ($q['options'] as $opt) {
                $this->assertArrayNotHasKey('is_correct', $opt);
                $this->assertArrayNotHasKey('score_value', $opt);
            }
        }
    }

    public function test_riasec_scoring_applies_reverse_scoring_normalizes_and_builds_code(): void
    {
        $student = User::where('email', 'siti.rahma@student.majorfit.id')->firstOrFail();
        $riasec = Assessment::where('type', Assessment::TYPE_RIASEC)
            ->with('questions.domain')
            ->firstOrFail();

        $startRes = $this->actingAs($student, 'sanctum')
            ->postJson("/api/v1/assessments/{$riasec->id}/attempts")
            ->assertCreated();

        $attemptId = $startRes->json('data.id');

        // Give Artistic (A) max effective score (5), Investigative (I) = 4, Social (S) = 3, others = 1
        // Accounting for reversed items (so effective score is exact!)
        $desiredEffective = ['A' => 5, 'I' => 4, 'S' => 3, 'R' => 1, 'E' => 1, 'C' => 1];
        $answersPayload = [];
        foreach ($riasec->questions as $q) {
            $eff = $desiredEffective[$q->domain->code];
            $rawChoice = $q->is_reversed ? (6 - $eff) : $eff;
            $answersPayload[] = [
                'question_id' => $q->id,
                'likert_value' => $rawChoice,
            ];
        }

        $this->actingAs($student, 'sanctum')
            ->putJson("/api/v1/attempts/{$attemptId}/answers", [
                'current_question_index' => 29,
                'answers' => $answersPayload,
            ])
            ->assertOk();

        $submitRes = $this->actingAs($student, 'sanctum')
            ->postJson("/api/v1/attempts/{$attemptId}/submit")
            ->assertOk();

        $submitRes->assertJsonPath('data.riasec_code', 'AIS');

        $details = collect($submitRes->json('data.details'))->keyBy('domain_code');
        $this->assertEquals(100.0, $details['A']['normalized_score']);
        $this->assertEquals(75.0, $details['I']['normalized_score']);
        $this->assertEquals(50.0, $details['S']['normalized_score']);
        $this->assertEquals(0.0, $details['R']['normalized_score']);

        // Duplicate submit must fail cleanly with 422
        $this->actingAs($student, 'sanctum')
            ->postJson("/api/v1/attempts/{$attemptId}/submit")
            ->assertStatus(422);
    }

    public function test_academic_scoring_grades_on_server_and_preserves_history(): void
    {
        $student = User::where('email', 'siti.rahma@student.majorfit.id')->firstOrFail();
        $academic = Assessment::where('type', Assessment::TYPE_ACADEMIC)
            ->with('questions.domain', 'questions.options')
            ->firstOrFail();

        $attempt1 = $this->actingAs($student, 'sanctum')
            ->postJson("/api/v1/assessments/{$academic->id}/attempts")
            ->assertCreated()
            ->json('data.id');

        // Answer all NUM and LOG correctly, VER and SPA incorrectly -> 50% overall
        $payload = [];
        foreach ($academic->questions as $q) {
            $wantCorrect = in_array($q->domain->code, ['NUM', 'LOG'], true);
            $opt = $q->options->firstWhere('is_correct', $wantCorrect);
            $payload[] = [
                'question_id' => $q->id,
                'option_id' => $opt->id,
            ];
        }

        $this->actingAs($student, 'sanctum')
            ->putJson("/api/v1/attempts/{$attempt1}/answers", ['answers' => $payload])
            ->assertOk();

        $res1 = $this->actingAs($student, 'sanctum')
            ->postJson("/api/v1/attempts/{$attempt1}/submit")
            ->assertOk();

        $res1->assertJsonPath('data.overall_score', 50);

        // Second attempt all correct -> 100%, history retains BOTH results
        $attempt2 = $this->actingAs($student, 'sanctum')
            ->postJson("/api/v1/assessments/{$academic->id}/attempts")
            ->assertCreated()
            ->json('data.id');

        $payloadAllCorrect = [];
        foreach ($academic->questions as $q) {
            $opt = $q->options->firstWhere('is_correct', true);
            $payloadAllCorrect[] = [
                'question_id' => $q->id,
                'option_id' => $opt->id,
            ];
        }

        $this->actingAs($student, 'sanctum')
            ->putJson("/api/v1/attempts/{$attempt2}/answers", ['answers' => $payloadAllCorrect])
            ->assertOk();

        $this->actingAs($student, 'sanctum')
            ->postJson("/api/v1/attempts/{$attempt2}/submit")
            ->assertOk()
            ->assertJsonPath('data.overall_score', 100);

        $history = $this->actingAs($student, 'sanctum')
            ->getJson('/api/v1/assessment-history?type=academic')
            ->assertOk();

        $this->assertCount(2, $history->json('data.results'));
        $this->assertEquals(50, $history->json('data.comparisons.academic.overall_delta'));
    }
}
