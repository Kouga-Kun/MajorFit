import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers/auth_provider.dart';
import '../../features/admin/academic_management/admin_academic_page.dart';
import '../../features/admin/analytics/admin_analytics_page.dart';
import '../../features/admin/audit_logs/admin_audit_logs_page.dart';
import '../../features/admin/career_management/admin_careers_page.dart';
import '../../features/admin/dashboard/admin_dashboard_page.dart';
import '../../features/admin/layout/admin_shell.dart';
import '../../features/admin/major_management/admin_majors_page.dart';
import '../../features/admin/question_management/admin_questions_page.dart';
import '../../features/admin/recommendation_settings/admin_major_profiles_page.dart';
import '../../features/admin/recommendation_settings/admin_recommendation_settings_page.dart';
import '../../features/admin/riasec_management/admin_riasec_page.dart';
import '../../features/admin/scholarship_management/admin_scholarships_page.dart';
import '../../features/admin/settings/admin_settings_page.dart';
import '../../features/admin/students/admin_students_page.dart';
import '../../features/admin/university_management/admin_universities_page.dart';
import '../../features/auth/forbidden_page.dart';
import '../../features/auth/forgot_password_page.dart';
import '../../features/auth/login_page.dart';
import '../../features/auth/register_page.dart';
import '../../features/auth/reset_password_page.dart';
import '../../features/student/academic_test/academic_test_page.dart';
import '../../features/student/career_planner/student_career_planner_page.dart';
import '../../features/student/careers/student_careers_page.dart';
import '../../features/student/dashboard/student_dashboard_page.dart';
import '../../features/student/favorites/student_favorites_page.dart';
import '../../features/student/layout/student_shell.dart';
import '../../features/student/profile/student_profile_page.dart';
import '../../features/student/recommendations/student_recommendations_page.dart';
import '../../features/student/results/student_results_page.dart';
import '../../features/student/riasec_test/riasec_test_page.dart';
import '../../features/student/scholarships/student_scholarships_page.dart';
import '../../features/student/universities/student_universities_page.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    ref.listen<AuthState>(authProvider, (_, _) => notifyListeners());
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);

  return GoRouter(
    initialLocation: '/login',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final loc = state.matchedLocation;

      // Wait for initial token verification
      if (!auth.isInitialized) {
        return null;
      }

      const publicRoutes = {'/login', '/register', '/forgot-password', '/reset-password'};
      final isPublic = publicRoutes.contains(loc);
      final isStudentRoute = loc.startsWith('/student');
      final isAdminRoute = loc.startsWith('/admin');

      if (!auth.isAuthenticated) {
        if (isPublic) return null;
        return '/login';
      }

      // Logged-in users visiting root or auth pages redirect to their verified role dashboard
      if (loc == '/' || isPublic) {
        return auth.homeRoute;
      }

      // Strict Role Route Guards (never rely only on hidden sidebar links!)
      if (isAdminRoute && !auth.isAdmin) {
        return '/forbidden';
      }
      if (isStudentRoute && !auth.isStudent) {
        return '/forbidden';
      }

      return null;
    },
    routes: [
      // Public Auth Routes (Unified Login for Student & Admin)
      GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterPage()),
      GoRoute(path: '/forgot-password', builder: (_, _) => const ForgotPasswordPage()),
      GoRoute(
        path: '/reset-password',
        builder: (_, state) => ResetPasswordPage(
          initialEmail: state.uri.queryParameters['email'],
          initialToken: state.uri.queryParameters['token'],
        ),
      ),
      GoRoute(path: '/forbidden', builder: (_, _) => const ForbiddenPage()),

      // Student Portal ShellRoute (11 Student Routes)
      ShellRoute(
        builder: (context, state, child) => StudentShell(
          currentLocation: state.matchedLocation,
          child: child,
        ),
        routes: [
          GoRoute(path: '/student/dashboard', builder: (_, _) => const StudentDashboardPage()),
          GoRoute(path: '/student/riasec-test', builder: (_, _) => const RiasecTestPage()),
          GoRoute(path: '/student/academic-test', builder: (_, _) => const AcademicTestPage()),
          GoRoute(path: '/student/results', builder: (_, _) => const StudentResultsPage()),
          GoRoute(path: '/student/recommendations', builder: (_, _) => const StudentRecommendationsPage()),
          GoRoute(path: '/student/careers', builder: (_, _) => const StudentCareersPage()),
          GoRoute(path: '/student/universities', builder: (_, _) => const StudentUniversitiesPage()),
          GoRoute(path: '/student/scholarships', builder: (_, _) => const StudentScholarshipsPage()),
          GoRoute(path: '/student/career-planner', builder: (_, _) => const StudentCareerPlannerPage()),
          GoRoute(path: '/student/favorites', builder: (_, _) => const StudentFavoritesPage()),
          GoRoute(path: '/student/profile', builder: (_, _) => const StudentProfilePage()),
        ],
      ),

      // Admin Console ShellRoute (14 Admin Routes)
      ShellRoute(
        builder: (context, state, child) => AdminShell(
          currentLocation: state.matchedLocation,
          child: child,
        ),
        routes: [
          GoRoute(path: '/admin/dashboard', builder: (_, _) => const AdminDashboardPage()),
          GoRoute(path: '/admin/students', builder: (_, _) => const AdminStudentsPage()),
          GoRoute(path: '/admin/riasec', builder: (_, _) => const AdminRiasecPage()),
          GoRoute(path: '/admin/academic-tests', builder: (_, _) => const AdminAcademicPage()),
          GoRoute(path: '/admin/questions', builder: (_, _) => const AdminQuestionsPage()),
          GoRoute(path: '/admin/majors', builder: (_, _) => const AdminMajorsPage()),
          GoRoute(path: '/admin/careers', builder: (_, _) => const AdminCareersPage()),
          GoRoute(path: '/admin/universities', builder: (_, _) => const AdminUniversitiesPage()),
          GoRoute(path: '/admin/scholarships', builder: (_, _) => const AdminScholarshipsPage()),
          GoRoute(path: '/admin/recommendation-settings', builder: (_, _) => const AdminRecommendationSettingsPage()),
          GoRoute(path: '/admin/major-profiles', builder: (_, _) => const AdminMajorProfilesPage()),
          GoRoute(path: '/admin/analytics', builder: (_, _) => const AdminAnalyticsPage()),
          GoRoute(path: '/admin/audit-logs', builder: (_, _) => const AdminAuditLogsPage()),
          GoRoute(path: '/admin/settings', builder: (_, _) => const AdminSettingsPage()),
        ],
      ),
    ],
  );
});
