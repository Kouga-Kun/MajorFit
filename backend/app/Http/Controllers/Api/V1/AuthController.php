<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Auth\ForgotPasswordRequest;
use App\Http\Requests\Auth\LoginRequest;
use App\Http\Requests\Auth\RegisterRequest;
use App\Http\Requests\Auth\ResetPasswordRequest;
use App\Models\StudentProfile;
use App\Models\SystemSetting;
use App\Models\User;
use App\Services\AuditLogService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;

class AuthController extends Controller
{
    public function __construct(private readonly AuditLogService $auditLog)
    {
    }

    public function register(RegisterRequest $request): JsonResponse
    {
        $regSetting = SystemSetting::where('key', 'allow_student_registration')->first();
        if ($regSetting && (($regSetting->value['enabled'] ?? true) === false)) {
            return response()->json([
                'success' => false,
                'message' => 'Pendaftaran siswa baru sedang ditutup sementara oleh administrator.',
            ], 403);
        }

        $validated = $request->validated();

        $user = DB::transaction(function () use ($validated): User {
            // Security: Never trust role from frontend; registration always creates a student account.
            $created = User::create([
                'name' => $validated['name'],
                'email' => strtolower(trim($validated['email'])),
                'password' => $validated['password'],
                'role' => User::ROLE_STUDENT,
                'status' => User::STATUS_ACTIVE,
                'last_login_at' => now(),
            ]);

            StudentProfile::create([
                'user_id' => $created->id,
                'education_level' => $validated['education_level'],
                'grade_level' => $validated['grade_level'],
                'school_name' => $validated['school_name'],
                'major_track' => $validated['major_track'] ?? null,
            ]);

            return $created->load('studentProfile');
        });

        $token = $user->createToken('majorfit-web')->plainTextToken;

        return response()->json([
            'success' => true,
            'message' => 'Registrasi berhasil. Selamat datang di MajorFit!',
            'data' => [
                'token' => $token,
                'token_type' => 'Bearer',
                'redirect_path' => '/student/dashboard',
                'user' => $this->formatUser($user),
            ],
        ], 201);
    }

    public function login(LoginRequest $request): JsonResponse
    {
        $validated = $request->validated();
        $email = strtolower(trim($validated['email']));

        $user = User::where('email', $email)->with('studentProfile')->first();

        if (! $user || ! Hash::check($validated['password'], $user->password)) {
            return response()->json([
                'success' => false,
                'message' => 'Email atau kata sandi tidak sesuai.',
            ], 401);
        }

        if (! $user->isActive()) {
            return response()->json([
                'success' => false,
                'message' => 'Akun Anda sedang dinonaktifkan. Silakan hubungi administrator MajorFit.',
            ], 403);
        }

        $user->update(['last_login_at' => now()]);
        $token = $user->createToken('majorfit-web')->plainTextToken;

        if ($user->isAdmin()) {
            $this->auditLog->log(
                $user,
                'admin.login',
                'User',
                $user->id,
                "Administrator {$user->name} ({$user->email}) berhasil login ke sistem.",
                null,
                null,
                $request
            );
        }

        return response()->json([
            'success' => true,
            'message' => 'Login berhasil.',
            'data' => [
                'token' => $token,
                'token_type' => 'Bearer',
                'redirect_path' => $user->isAdmin() ? '/admin/dashboard' : '/student/dashboard',
                'user' => $this->formatUser($user),
            ],
        ]);
    }

    public function logout(Request $request): JsonResponse
    {
        $user = $request->user();

        if ($user && $user->isAdmin()) {
            $this->auditLog->log(
                $user,
                'admin.logout',
                'User',
                $user->id,
                "Administrator {$user->name} keluar dari sesi.",
                null,
                null,
                $request
            );
        }

        $user?->currentAccessToken()?->delete();

        return response()->json([
            'success' => true,
            'message' => 'Logout berhasil. Sesi Anda telah diakhiri.',
        ]);
    }

    public function me(Request $request): JsonResponse
    {
        $user = $request->user()->load('studentProfile');

        return response()->json([
            'success' => true,
            'data' => [
                'user' => $this->formatUser($user),
                'redirect_path' => $user->isAdmin() ? '/admin/dashboard' : '/student/dashboard',
            ],
        ]);
    }

    public function forgotPassword(ForgotPasswordRequest $request): JsonResponse
    {
        $email = strtolower(trim($request->validated()['email']));
        $user = User::where('email', $email)->first();

        $debugToken = null;
        if ($user) {
            $plainToken = Str::random(40);
            DB::table('password_reset_tokens')->updateOrInsert(
                ['email' => $email],
                [
                    'token' => Hash::make($plainToken),
                    'created_at' => now(),
                ]
            );

            Log::info('MajorFit password reset token generated', [
                'email' => $email,
                'reset_token' => $plainToken,
            ]);

            if (app()->environment(['local', 'testing'])) {
                $debugToken = $plainToken;
            }
        }

        $payload = [
            'success' => true,
            'message' => 'Jika email terdaftar di MajorFit, instruksi reset kata sandi telah diproses.',
        ];

        if ($debugToken !== null) {
            $payload['data'] = [
                'dev_reset_token' => $debugToken,
                'note' => 'Token ditampilkan hanya pada environment lokal/pengujian untuk memudahkan verifikasi.',
            ];
        }

        return response()->json($payload);
    }

    public function resetPassword(ResetPasswordRequest $request): JsonResponse
    {
        $validated = $request->validated();
        $email = strtolower(trim($validated['email']));

        $record = DB::table('password_reset_tokens')->where('email', $email)->first();
        if (! $record || ! Hash::check($validated['token'], $record->token)) {
            return response()->json([
                'success' => false,
                'message' => 'Token reset kata sandi tidak valid atau sudah kadaluarsa.',
            ], 422);
        }

        if ($record->created_at && now()->diffInMinutes($record->created_at) > 60) {
            DB::table('password_reset_tokens')->where('email', $email)->delete();

            return response()->json([
                'success' => false,
                'message' => 'Token reset kata sandi telah kadaluarsa. Silakan ajukan permintaan baru.',
            ], 422);
        }

        $user = User::where('email', $email)->first();
        if (! $user) {
            return response()->json([
                'success' => false,
                'message' => 'Pengguna tidak ditemukan.',
            ], 404);
        }

        DB::transaction(function () use ($user, $validated, $email): void {
            $user->update(['password' => $validated['password']]);
            $user->tokens()->delete();
            DB::table('password_reset_tokens')->where('email', $email)->delete();
        });

        return response()->json([
            'success' => true,
            'message' => 'Kata sandi berhasil diperbarui. Silakan login kembali dengan kata sandi baru.',
        ]);
    }

    private function formatUser(User $user): array
    {
        return [
            'id' => $user->id,
            'name' => $user->name,
            'email' => $user->email,
            'role' => $user->role,
            'status' => $user->status,
            'avatar_url' => $user->avatar_url,
            'last_login_at' => $user->last_login_at?->toIso8601String(),
            'created_at' => $user->created_at?->toIso8601String(),
            'student_profile' => $user->studentProfile ? [
                'education_level' => $user->studentProfile->education_level,
                'school_name' => $user->studentProfile->school_name,
                'grade_level' => $user->studentProfile->grade_level,
                'major_track' => $user->studentProfile->major_track,
                'phone' => $user->studentProfile->phone,
                'city' => $user->studentProfile->city,
                'province' => $user->studentProfile->province,
                'birth_date' => $user->studentProfile->birth_date?->format('Y-m-d'),
                'target_graduation_year' => $user->studentProfile->target_graduation_year,
                'bio' => $user->studentProfile->bio,
            ] : null,
        ];
    }
}
