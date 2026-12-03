<?php

namespace Tests\Feature;

use App\Models\RecommendationRun;
use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class RecommendationAndVersioningTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
    }

    public function test_recommendation_requires_both_riasec_and_academic_tests(): void
    {
        $siti = User::where('email', 'siti.rahma@student.majorfit.id')->firstOrFail();

        $this->actingAs($siti, 'sanctum')
            ->postJson('/api/v1/recommendations/generate')
            ->assertStatus(422)
            ->assertJsonStructure(['errors' => ['assessments', 'missing_tests']]);
    }

    public function test_recommendation_uses_configured_weights_and_preserves_historical_snapshots(): void
    {
        $budi = User::where('email', 'budi.santoso@student.majorfit.id')->firstOrFail();
        $admin = User::where('email', 'admin@majorfit.id')->firstOrFail();

        // Budi already has v1 run (70/30) from seeder
        $v1Run = RecommendationRun::where('user_id', $budi->id)->firstOrFail();
        $this->assertEquals(1, $v1Run->algorithm_version);
        $this->assertEquals(70.0, $v1Run->interest_weight);
        $this->assertEquals(30.0, $v1Run->academic_weight);
        $v1TopScore = (float) $v1Run->items()->orderBy('rank')->first()->final_score;

        // Invalid weight sum must fail with 422
        $this->actingAs($admin, 'sanctum')
            ->putJson('/api/v1/admin/recommendation-config', [
                'interest_weight' => 80,
                'academic_weight' => 30,
            ])
            ->assertStatus(422);

        // Valid update to 60/40 creates v2 and logs Audit Log
        $this->actingAs($admin, 'sanctum')
            ->putJson('/api/v1/admin/recommendation-config', [
                'interest_weight' => 60,
                'academic_weight' => 40,
                'notes' => 'Pengujian bobot 60/40',
            ])
            ->assertCreated()
            ->assertJsonPath('data.version', 2);

        $this->assertDatabaseHas('admin_audit_logs', [
            'action' => 'recommendation_config.updated',
        ]);

        // Historical v1 run MUST remain unchanged!
        $v1Run->refresh();
        $this->assertEquals(70.0, $v1Run->interest_weight);
        $this->assertEquals($v1TopScore, (float) $v1Run->items()->orderBy('rank')->first()->final_score);

        // Generating a new recommendation for Budi uses v2 (60/40)
        $v2Response = $this->actingAs($budi, 'sanctum')
            ->postJson('/api/v1/recommendations/generate')
            ->assertCreated()
            ->assertJsonPath('data.algorithm_version', 2)
            ->assertJsonPath('data.interest_weight', 60)
            ->assertJsonPath('data.academic_weight', 40);

        $items = $v2Response->json('data.items');
        $this->assertNotEmpty($items);
        // Verify sorted descending by final_score
        for ($i = 1; $i < count($items); $i++) {
            $this->assertGreaterThanOrEqual($items[$i]['final_score'], $items[$i - 1]['final_score']);
        }
        // Verify formula accuracy on top item: 0.60 * interest + 0.40 * academic
        $top = $items[0];
        $expected = round(0.60 * $top['interest_fit_score'] + 0.40 * $top['academic_fit_score'], 2);
        $this->assertEquals($expected, $top['final_score']);
    }
}
