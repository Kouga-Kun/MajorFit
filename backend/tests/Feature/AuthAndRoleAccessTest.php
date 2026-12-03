<?php

namespace Tests\Feature;

use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AuthAndRoleAccessTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
    }

    public function test_student_registration_ignores_role_from_payload_and_assigns_student(): void
    {
        $response = $this->postJson('/api/v1/auth/register', [
            'name' => 'Rina Kartika',
            'email' => 'rina.kartika@student.majorfit.id',
            'password' => 'Password123!',
            'password_confirmation' => 'Password123!',
            'role' => 'admin', // Malicious attempt to escalate role
            'education_level' => 'SMA',
            'grade_level' => '12',
            'school_name' => 'SMA Negeri 1 Surabaya',
            'major_track' => 'MIPA',
        ]);

        $response->assertCreated()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.user.role', 'student')
            ->assertJsonPath('data.redirect_path', '/student/dashboard');

        $this->assertDatabaseHas('users', [
            'email' => 'rina.kartika@student.majorfit.id',
            'role' => 'student',
        ]);
    }

    public function test_single_login_redirects_student_and_admin_to_distinct_dashboards(): void
    {
        $studentLogin = $this->postJson('/api/v1/auth/login', [
            'email' => 'budi.santoso@student.majorfit.id',
            'password' => 'StudentMajorFit123!',
        ]);

        $studentLogin->assertOk()
            ->assertJsonPath('data.user.role', 'student')
            ->assertJsonPath('data.redirect_path', '/student/dashboard');

        $adminLogin = $this->postJson('/api/v1/auth/login', [
            'email' => 'admin@majorfit.id',
            'password' => 'AdminMajorFit123!',
        ]);

        $adminLogin->assertOk()
            ->assertJsonPath('data.user.role', 'admin')
            ->assertJsonPath('data.redirect_path', '/admin/dashboard');

        $this->assertDatabaseHas('admin_audit_logs', [
            'action' => 'admin.login',
        ]);
    }

    public function test_unauthenticated_requests_return_401(): void
    {
        $this->getJson('/api/v1/student/dashboard')->assertUnauthorized();
        $this->getJson('/api/v1/admin/dashboard')->assertUnauthorized();
        $this->getJson('/api/v1/auth/me')->assertUnauthorized();
    }

    public function test_student_cannot_access_admin_endpoints_and_receives_403(): void
    {
        $student = User::where('email', 'budi.santoso@student.majorfit.id')->firstOrFail();

        $this->actingAs($student, 'sanctum')
            ->getJson('/api/v1/admin/dashboard')
            ->assertForbidden();

        $this->actingAs($student, 'sanctum')
            ->getJson('/api/v1/admin/students')
            ->assertForbidden();

        $this->actingAs($student, 'sanctum')
            ->putJson('/api/v1/admin/recommendation-config', [
                'interest_weight' => 50,
                'academic_weight' => 50,
            ])
            ->assertForbidden();
    }

    public function test_logout_revokes_token_and_blocks_private_routes(): void
    {
        $login = $this->postJson('/api/v1/auth/login', [
            'email' => 'budi.santoso@student.majorfit.id',
            'password' => 'StudentMajorFit123!',
        ])->assertOk();

        $token = $login->json('data.token');

        $this->withHeader('Authorization', "Bearer {$token}")
            ->getJson('/api/v1/auth/me')
            ->assertOk();

        $this->withHeader('Authorization', "Bearer {$token}")
            ->postJson('/api/v1/auth/logout')
            ->assertOk();

        // Clear cached auth guard state within the same test process
        $this->app['auth']->forgetGuards();

        $this->withHeader('Authorization', "Bearer {$token}")
            ->getJson('/api/v1/auth/me')
            ->assertUnauthorized();
    }

    public function test_forgot_and_reset_password_flow(): void
    {
        $forgot = $this->postJson('/api/v1/auth/forgot-password', [
            'email' => 'siti.rahma@student.majorfit.id',
        ])->assertOk();

        $token = $forgot->json('data.dev_reset_token');
        $this->assertNotEmpty($token);

        $this->postJson('/api/v1/auth/reset-password', [
            'email' => 'siti.rahma@student.majorfit.id',
            'token' => $token,
            'password' => 'NewSecret123!',
            'password_confirmation' => 'NewSecret123!',
        ])->assertOk();

        $this->postJson('/api/v1/auth/login', [
            'email' => 'siti.rahma@student.majorfit.id',
            'password' => 'NewSecret123!',
        ])->assertOk();
    }
}
