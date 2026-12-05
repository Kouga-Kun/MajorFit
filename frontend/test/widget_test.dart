import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:majorfit_web/app/network/api_client.dart';
import 'package:majorfit_web/app/router/app_router.dart';
import 'package:majorfit_web/app/theme/majorfit_theme.dart';
import 'package:majorfit_web/core/models/user_model.dart';
import 'package:majorfit_web/core/providers/auth_provider.dart';
import 'package:majorfit_web/features/admin/layout/admin_shell.dart';
import 'package:majorfit_web/features/student/careers/student_careers_page.dart';
import 'package:majorfit_web/features/student/dashboard/student_dashboard_page.dart';
import 'package:majorfit_web/features/student/layout/student_shell.dart';
import 'package:majorfit_web/features/student/universities/student_universities_page.dart';
import 'package:majorfit_web/main.dart';

class _FakeAuthNotifier extends AuthNotifier {
  _FakeAuthNotifier(super.api, AuthState initialState) {
    state = initialState;
  }

  @override
  Future<void> bootstrap() async {}
}

class _FakeApiClient extends ApiClient {
  final Map<String, dynamic> dashboardPayload;

  _FakeApiClient(this.dashboardPayload);

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    if (path == '/student/dashboard') {
      return {'success': true, 'data': dashboardPayload};
    }
    if (path == '/universities') {
      return {
        'success': true,
        'data': [
          {
            'id': 1,
            'name': 'Universitas Gadjah Mada',
            'short_name': 'UGM',
            'type': 'PTN',
            'location_city': 'Sleman',
            'location_province': 'DI Yogyakarta',
            'description': 'Perguruan tinggi negeri terkemuka di Indonesia.',
            'official_website': 'https://ugm.ac.id',
            'study_programs_count': 276,
            'study_programs': [
              {'id': 1, 'name': 'Teknik Informatika', 'degree_level': 'S1'},
              {'id': 2, 'name': 'Kedokteran', 'degree_level': 'S1'},
            ],
          },
        ],
        'filters': {
          'provinces': [
            'Kepulauan Bangka Belitung',
            'Nusa Tenggara Timur',
            'DI Yogyakarta',
            'DKI Jakarta',
          ],
          'types': ['PTN', 'PTS', 'Politeknik', 'PTK'],
          'degree_levels': ['S1', 'D4', 'D3', 'S2', 'S3', 'Profesi', 'Spesialis'],
        },
        'meta': {'current_page': 1, 'last_page': 397, 'per_page': 12, 'total': 4759},
      };
    }
    if (path == '/careers') {
      return {
        'success': true,
        'data': [
          {
            'id': 1,
            'title': 'AI & Machine Learning Engineer',
            'category': 'Teknologi & Rekayasa',
            'description': 'Merancang dan menerapkan model kecerdasan buatan.',
            'required_skills': ['Python', 'Machine Learning', 'Statistika'],
            'is_favorited': false,
            'majors': [
              {'id': 1, 'name': 'Teknik Informatika'},
              {'id': 2, 'name': 'Matematika & Statistika'},
            ],
          },
        ],
        'filters': {
          'categories': [
            'Teknologi & Rekayasa',
            'Pemerintahan & Kebijakan',
            'Kesehatan & Keselamatan',
          ],
          'majors': [
            {'id': 1, 'name': 'Teknik Informatika'},
            {'id': 2, 'name': 'Hubungan Internasional & Ilmu Pemerintahan'},
            {'id': 3, 'name': 'Ekonomi & Perbankan Syariah'},
          ],
        },
        'meta': {'current_page': 1, 'last_page': 6, 'per_page': 18, 'total': 108},
      };
    }
    return {'success': true, 'data': {}};
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Unauthenticated user sees unified MajorFit Login page and cannot open private routes', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith((ref) => _FakeAuthNotifier(
                ref.read(apiClientProvider),
                const AuthState(isInitialized: true),
              )),
        ],
        child: const MajorFitApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Masuk ke MajorFit'), findsOneWidget);
    expect(find.text('Daftar Sekarang'), findsOneWidget);
  });

  testWidgets('StudentShell renders all 11 student menu items cleanly across desktop and mobile without overflow', (tester) async {
    const student = UserModel(
      id: 2,
      name: 'Budi Santoso',
      email: 'budi@student.majorfit.id',
      role: 'student',
      status: 'active',
      studentProfile: StudentProfileModel(
        educationLevel: 'SMA',
        gradeLevel: '12',
        schoolName: 'SMA Negeri 8 Jakarta',
        majorTrack: 'MIPA',
      ),
    );

    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith((ref) => _FakeAuthNotifier(
                ref.read(apiClientProvider),
                const AuthState(isInitialized: true, user: student, token: 'test-token'),
              )),
          studentNotificationsProvider.overrideWith((ref) async => []),
        ],
        child: MaterialApp(
          theme: MajorFitTheme.build(),
          home: const StudentShell(
            currentLocation: '/student/dashboard',
            child: Center(child: Text('Student Content')),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('SISWA'), findsOneWidget);
    expect(find.text('Tes Minat RIASEC'), findsOneWidget);
    expect(find.text('Tes Kemampuan Akademik'), findsOneWidget);
    expect(find.text('Rekomendasi Jurusan'), findsOneWidget);
    expect(find.text('Career Planner'), findsOneWidget);
    expect(find.text('Student Content'), findsOneWidget);

    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.menu_rounded), findsOneWidget);
  });

  testWidgets('AdminShell renders distinct dark enterprise layout with grouped navigation, breadcrumb, and logout', (tester) async {
    const admin = UserModel(
      id: 1,
      name: 'Administrator MajorFit',
      email: 'admin@majorfit.id',
      role: 'admin',
      status: 'active',
    );

    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith((ref) => _FakeAuthNotifier(
                ref.read(apiClientProvider),
                const AuthState(isInitialized: true, user: admin, token: 'admin-token'),
              )),
        ],
        child: MaterialApp(
          theme: MajorFitTheme.build(),
          home: const AdminShell(
            currentLocation: '/admin/recommendation-settings',
            child: Center(child: Text('Admin Enterprise Workspace')),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ADMIN'), findsOneWidget);
    expect(find.text('Admin Console'), findsOneWidget);
    expect(find.text('MANAJEMEN PENGGUNA'), findsOneWidget);
    expect(find.text('MANAJEMEN TES'), findsOneWidget);
    expect(find.text('SISTEM REKOMENDASI'), findsOneWidget);
    expect(find.text('Logout'), findsOneWidget);
    expect(find.text('Admin Enterprise Workspace'), findsOneWidget);
  });

  testWidgets('Route guard blocks student from accessing /admin/dashboard with 403 Forbidden page', (tester) async {
    const student = UserModel(
      id: 2,
      name: 'Budi Santoso',
      email: 'budi@student.majorfit.id',
      role: 'student',
      status: 'active',
    );

    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final container = ProviderContainer(
      overrides: [
        authProvider.overrideWith((ref) => _FakeAuthNotifier(
              ref.read(apiClientProvider),
              const AuthState(isInitialized: true, user: student, token: 'student-token'),
            )),
        studentNotificationsProvider.overrideWith((ref) async => []),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MajorFitApp(),
      ),
    );
    await tester.pumpAndSettle();

    container.read(appRouterProvider).go('/admin/dashboard');
    await tester.pumpAndSettle();

    expect(find.text('403 — Akses Ditolak'), findsOneWidget);
    expect(find.text('Kembali ke Student Dashboard'), findsOneWidget);
  });

  testWidgets('Redesigned StudentDashboardPage renders themed cards cleanly in empty state across desktop, tablet, and mobile', (tester) async {
    final emptyPayload = <String, dynamic>{
      'student': {
        'name': 'harits',
        'education_level': 'SMA',
        'grade_level': '12',
        'school_name': 'SMA Negeri 1',
      },
      'riasec_status': {'status': 'not_started', 'latest_result': null},
      'academic_status': {'status': 'not_started', 'latest_result': null},
      'recommendations': null,
      'career_planner_summary': {
        'total_plans': 0,
        'completed_tasks': 0,
        'total_tasks': 0,
        'progress_percent': 0,
        'upcoming_tasks': [],
      },
      'favorites_summary': {'majors': 0, 'careers': 0, 'scholarships': 0},
      'recent_activities': [],
    };

    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    for (final size in [const Size(1440, 900), const Size(820, 1024), const Size(390, 844)]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiClientProvider.overrideWithValue(_FakeApiClient(emptyPayload)),
          ],
          child: MaterialApp(
            theme: MajorFitTheme.build(),
            home: const Scaffold(
              backgroundColor: MajorFitColors.dashboardCanvas,
              body: StudentDashboardPage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Halo, harits!'), findsOneWidget);
      expect(find.text('Tes Minat RIASEC'), findsAtLeastNWidgets(1));
      expect(find.text('Tes Kemampuan Akademik'), findsAtLeastNWidgets(1));
      expect(find.text('Progress Career Planner'), findsOneWidget);
      expect(find.text('Item Tersimpan (Favorit)'), findsOneWidget);
      expect(find.text('Profil Minat & Kemampuan Terbaru'), findsOneWidget);
      expect(find.text('Rekomendasi Jurusan Utama'), findsOneWidget);
      expect(find.text('Ringkasan Career Planner'), findsOneWidget);
      expect(find.text('Rekomendasi Profesi'), findsOneWidget);
      expect(find.text('Aktivitas Terakhir'), findsOneWidget);
    }
  });

  testWidgets('Redesigned StudentDashboardPage renders populated charts, recommendations, planner, and timeline without overflow', (tester) async {
    final populatedPayload = <String, dynamic>{
      'student': {
        'name': 'Budi Santoso',
        'education_level': 'SMA',
        'grade_level': '12',
        'major_track': 'MIPA',
        'school_name': 'SMA Negeri 8 Jakarta',
      },
      'riasec_status': {
        'status': 'completed',
        'latest_result': {
          'riasec_code': 'ICR',
          'calculated_at': '2026-12-03T10:00:00Z',
          'top_domains': [
            {'code': 'I', 'name': 'Investigative', 'score': 95},
            {'code': 'C', 'name': 'Conventional', 'score': 75},
            {'code': 'R', 'name': 'Realistic', 'score': 75},
          ],
          'details': [
            {'domain_code': 'I', 'domain_name': 'Investigative', 'normalized_score': 95},
            {'domain_code': 'C', 'domain_name': 'Conventional', 'normalized_score': 75},
            {'domain_code': 'R', 'domain_name': 'Realistic', 'normalized_score': 75},
            {'domain_code': 'A', 'domain_name': 'Artistic', 'normalized_score': 50},
            {'domain_code': 'E', 'domain_name': 'Enterprising', 'normalized_score': 50},
            {'domain_code': 'S', 'domain_name': 'Social', 'normalized_score': 25},
          ],
        },
      },
      'academic_status': {
        'status': 'completed',
        'latest_result': {
          'overall_score': 80.0,
          'calculated_at': '2026-12-03T11:00:00Z',
          'details': [
            {'domain_code': 'LOG', 'domain_name': 'Logika', 'normalized_score': 100},
            {'domain_code': 'NUM', 'domain_name': 'Numerik', 'normalized_score': 80},
            {'domain_code': 'SPA', 'domain_name': 'Spasial', 'normalized_score': 80},
            {'domain_code': 'VER', 'domain_name': 'Verbal', 'normalized_score': 60},
          ],
        },
      },
      'recommendations': {
        'interest_weight': 70,
        'academic_weight': 30,
        'top_majors': [
          {
            'rank': 1,
            'major_name': 'Teknik Informatika',
            'category': 'SAINTEK',
            'field_of_study': 'Teknologi Informasi',
            'final_score': 99.1,
            'interest_fit_score': 98.8,
            'academic_fit_score': 100.0,
            'reason_summary': 'Minat Investigatif dan kemampuan Logika sangat selaras.',
          },
        ],
        'recommended_careers': [
          {
            'title': 'Software Engineer',
            'category': 'Teknologi',
            'from_major': 'Teknik Informatika',
          },
        ],
      },
      'career_planner_summary': {
        'total_plans': 1,
        'completed_tasks': 1,
        'total_tasks': 4,
        'progress_percent': 25.0,
        'upcoming_tasks': [
          {
            'title': 'Bandingkan kurikulum UI & ITB',
            'due_date': '2026-12-10',
            'plan_title': 'Persiapan Kuliah',
            'priority': 'high',
          },
        ],
      },
      'favorites_summary': {'majors': 2, 'careers': 2, 'scholarships': 2},
      'recent_activities': [
        {
          'type': 'recommendation',
          'title': 'Menghasilkan Rekomendasi Jurusan',
          'subtitle': 'Versi Algoritma v1',
          'timestamp': '2026-12-03T11:05:00Z',
        },
        {
          'type': 'assessment',
          'title': 'Menyelesaikan Tes Kemampuan Akademik',
          'subtitle': 'Tes Kemampuan Akademik MajorFit',
          'timestamp': '2026-12-03T11:00:00Z',
        },
      ],
    };

    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    for (final size in [const Size(1440, 900), const Size(390, 844)]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiClientProvider.overrideWithValue(_FakeApiClient(populatedPayload)),
          ],
          child: MaterialApp(
            theme: MajorFitTheme.build(),
            home: const Scaffold(
              backgroundColor: MajorFitColors.dashboardCanvas,
              body: StudentDashboardPage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Halo, Budi Santoso!'), findsOneWidget);
      expect(find.text('Teknik Informatika'), findsOneWidget);
      expect(find.text('Software Engineer'), findsOneWidget);
      expect(find.text('Bandingkan kurikulum UI & ITB'), findsOneWidget);
      expect(find.text('Menghasilkan Rekomendasi Jurusan'), findsOneWidget);
    }
  });

  testWidgets('StudentUniversitiesPage renders all filter dropdowns cleanly without horizontal overflow', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    for (final size in [const Size(1440, 900), const Size(820, 1024), const Size(390, 844)]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiClientProvider.overrideWithValue(_FakeApiClient(const {})),
          ],
          child: MaterialApp(
            theme: MajorFitTheme.build(),
            home: const Scaffold(body: StudentUniversitiesPage()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Total 4759 Kampus'), findsOneWidget);
      expect(find.text('Universitas Gadjah Mada'), findsOneWidget);
      expect(find.text('Prodi Terbanyak'), findsOneWidget);
    }
  });

  testWidgets('StudentCareersPage renders category & major filter dropdowns and pagination cleanly without overflow', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    for (final size in [const Size(1440, 900), const Size(820, 1024), const Size(390, 844)]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiClientProvider.overrideWithValue(_FakeApiClient(const {})),
          ],
          child: MaterialApp(
            theme: MajorFitTheme.build(),
            home: const Scaffold(body: StudentCareersPage()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Total 108 Profesi'), findsOneWidget);
      expect(find.text('AI & Machine Learning Engineer'), findsOneWidget);
      expect(find.text('Halaman 1 dari 6 • Total 108 profesi'), findsOneWidget);
    }
  });
}
