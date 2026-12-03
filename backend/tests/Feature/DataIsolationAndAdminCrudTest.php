<?php

namespace Tests\Feature;

use App\Models\AssessmentAttempt;
use App\Models\CareerPlan;
use App\Models\Major;
use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class DataIsolationAndAdminCrudTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
    }

    public function test_student_cannot_access_or_modify_another_students_private_data(): void
    {
        $budi = User::where('email', 'budi.santoso@student.majorfit.id')->firstOrFail();
        $siti = User::where('email', 'siti.rahma@student.majorfit.id')->firstOrFail();

        $budiAttempt = AssessmentAttempt::where('user_id', $budi->id)->firstOrFail();
        $budiPlan = CareerPlan::where('user_id', $budi->id)->firstOrFail();
        $budiTask = $budiPlan->tasks()->firstOrFail();

        // Siti cannot view Budi's attempt or result
        $this->actingAs($siti, 'sanctum')
            ->getJson("/api/v1/attempts/{$budiAttempt->id}")
            ->assertForbidden();

        $this->actingAs($siti, 'sanctum')
            ->getJson("/api/v1/attempts/{$budiAttempt->id}/result")
            ->assertForbidden();

        // Siti cannot update or delete Budi's career plan or task
        $this->actingAs($siti, 'sanctum')
            ->putJson("/api/v1/career-plans/{$budiPlan->id}", ['title' => 'Hijacked'])
            ->assertForbidden();

        $this->actingAs($siti, 'sanctum')
            ->deleteJson("/api/v1/career-plans/{$budiPlan->id}")
            ->assertForbidden();

        $this->actingAs($siti, 'sanctum')
            ->putJson("/api/v1/career-plan-tasks/{$budiTask->id}", ['status' => 'done'])
            ->assertForbidden();
    }

    public function test_admin_crud_analytics_and_audit_logging_work_end_to_end(): void
    {
        $admin = User::where('email', 'admin@majorfit.id')->firstOrFail();
        $siti = User::where('email', 'siti.rahma@student.majorfit.id')->firstOrFail();

        // Admin dashboard returns real DB statistics
        $dash = $this->actingAs($admin, 'sanctum')
            ->getJson('/api/v1/admin/dashboard?period=30d')
            ->assertOk();

        $this->assertEquals(3, $dash->json('data.kpis.total_students'));
        $this->assertGreaterThanOrEqual(1, $dash->json('data.kpis.riasec_attempts'));

        // Admin creates a new Major with RIASEC & Academic profiles
        $majorRes = $this->actingAs($admin, 'sanctum')
            ->postJson('/api/v1/admin/majors', [
                'name' => 'Teknik Biomedis',
                'category' => 'SAINTEK',
                'field_of_study' => 'Kesehatan & Rekayasa',
                'description' => 'Memadukan prinsip rekayasa dan ilmu kedokteran untuk teknologi alat kesehatan.',
                'riasec_profile' => ['R' => 75, 'I' => 95, 'A' => 35, 'S' => 70, 'E' => 40, 'C' => 60],
                'academic_profile' => ['NUM' => 85, 'VER' => 70, 'LOG' => 88, 'SPA' => 80],
            ])
            ->assertCreated();

        $majorId = $majorRes->json('data.id');

        // Admin updates major profile
        $this->actingAs($admin, 'sanctum')
            ->putJson("/api/v1/admin/majors/{$majorId}/profiles", [
                'riasec_profile' => ['R' => 80, 'I' => 95, 'A' => 35, 'S' => 70, 'E' => 45, 'C' => 60],
                'academic_profile' => ['NUM' => 85, 'VER' => 72, 'LOG' => 90, 'SPA' => 82],
            ])
            ->assertOk();

        // Admin creates a Career linked to the new major
        $this->actingAs($admin, 'sanctum')
            ->postJson('/api/v1/admin/careers', [
                'title' => 'Biomedical Engineer',
                'category' => 'Kesehatan & Rekayasa',
                'description' => 'Merancang dan memelihara peralatan medis modern.',
                'major_ids' => [$majorId],
            ])
            ->assertCreated();

        // Admin creates a University and a nested Study Program
        $univRes = $this->actingAs($admin, 'sanctum')
            ->postJson('/api/v1/admin/universities', [
                'name' => 'Universitas Airlangga',
                'short_name' => 'UNAIR',
                'location_city' => 'Surabaya',
                'location_province' => 'Jawa Timur',
                'type' => 'PTN',
                'description' => 'Perguruan tinggi negeri di Surabaya.',
                'official_website' => 'https://unair.ac.id',
            ])
            ->assertCreated();

        $univId = $univRes->json('data.id');

        $this->actingAs($admin, 'sanctum')
            ->postJson("/api/v1/admin/universities/{$univId}/programs", [
                'name' => 'Teknik Biomedis',
                'major_id' => $majorId,
                'degree_level' => 'S1',
                'faculty' => 'Fakultas Sains dan Teknologi',
            ])
            ->assertCreated();

        // Admin creates a Scholarship
        $this->actingAs($admin, 'sanctum')
            ->postJson('/api/v1/admin/scholarships', [
                'name' => 'Beasiswa Riset Kesehatan Nasional',
                'provider' => 'Yayasan Sains Indonesia',
                'category' => 'Swasta',
                'education_level' => 'S1',
                'description' => 'Bantuan pendidikan bagi calon mahasiswa teknik biomedis.',
                'status' => 'open',
                'major_ids' => [$majorId],
            ])
            ->assertCreated();

        // Admin suspends and reactivates student
        $this->actingAs($admin, 'sanctum')
            ->patchJson("/api/v1/admin/students/{$siti->id}/status", ['status' => 'suspended'])
            ->assertOk();

        $this->postJson('/api/v1/auth/login', [
            'email' => 'siti.rahma@student.majorfit.id',
            'password' => 'StudentMajorFit123!',
        ])->assertForbidden();

        $this->actingAs($admin, 'sanctum')
            ->patchJson("/api/v1/admin/students/{$siti->id}/status", ['status' => 'active'])
            ->assertOk();

        // Audit logs captured all admin actions
        $logs = $this->actingAs($admin, 'sanctum')
            ->getJson('/api/v1/admin/audit-logs')
            ->assertOk();

        $this->assertGreaterThanOrEqual(6, $logs->json('meta.total'));

        // Clean archive check
        $this->actingAs($admin, 'sanctum')
            ->deleteJson("/api/v1/admin/majors/{$majorId}")
            ->assertOk();
        $this->assertSoftDeleted(Major::class, ['id' => $majorId]);
    }
}
