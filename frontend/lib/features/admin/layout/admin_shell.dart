import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';

class AdminNavItem {
  final String label;
  final String group;
  final String route;
  final IconData icon;

  const AdminNavItem({
    required this.label,
    required this.group,
    required this.route,
    required this.icon,
  });
}

class AdminNavGroup {
  final String title;
  final List<AdminNavItem> items;

  const AdminNavGroup({required this.title, required this.items});
}

const List<AdminNavGroup> kAdminNavGroups = [
  AdminNavGroup(
    title: 'DASHBOARD',
    items: [
      AdminNavItem(
        label: 'Dashboard Admin',
        group: 'Dashboard',
        route: '/admin/dashboard',
        icon: Icons.space_dashboard_outlined,
      ),
    ],
  ),
  AdminNavGroup(
    title: 'MANAJEMEN PENGGUNA',
    items: [
      AdminNavItem(
        label: 'Manajemen Siswa',
        group: 'Manajemen Pengguna',
        route: '/admin/students',
        icon: Icons.groups_outlined,
      ),
    ],
  ),
  AdminNavGroup(
    title: 'MANAJEMEN TES',
    items: [
      AdminNavItem(
        label: 'Manajemen Tes RIASEC',
        group: 'Manajemen Tes',
        route: '/admin/riasec',
        icon: Icons.psychology_alt_outlined,
      ),
      AdminNavItem(
        label: 'Manajemen Tes Akademik',
        group: 'Manajemen Tes',
        route: '/admin/academic-tests',
        icon: Icons.quiz_outlined,
      ),
      AdminNavItem(
        label: 'Manajemen Pertanyaan',
        group: 'Manajemen Tes',
        route: '/admin/questions',
        icon: Icons.list_alt_rounded,
      ),
    ],
  ),
  AdminNavGroup(
    title: 'MANAJEMEN PENDIDIKAN & KARIER',
    items: [
      AdminNavItem(
        label: 'Manajemen Jurusan',
        group: 'Pendidikan & Karier',
        route: '/admin/majors',
        icon: Icons.school_outlined,
      ),
      AdminNavItem(
        label: 'Manajemen Profesi',
        group: 'Pendidikan & Karier',
        route: '/admin/careers',
        icon: Icons.work_history_outlined,
      ),
      AdminNavItem(
        label: 'Manajemen Universitas',
        group: 'Pendidikan & Karier',
        route: '/admin/universities',
        icon: Icons.account_balance_outlined,
      ),
      AdminNavItem(
        label: 'Manajemen Beasiswa',
        group: 'Pendidikan & Karier',
        route: '/admin/scholarships',
        icon: Icons.workspace_premium_outlined,
      ),
    ],
  ),
  AdminNavGroup(
    title: 'SISTEM REKOMENDASI',
    items: [
      AdminNavItem(
        label: 'Konfigurasi Algoritma',
        group: 'Sistem Rekomendasi',
        route: '/admin/recommendation-settings',
        icon: Icons.tune_rounded,
      ),
      AdminNavItem(
        label: 'Profil Kecocokan Jurusan',
        group: 'Sistem Rekomendasi',
        route: '/admin/major-profiles',
        icon: Icons.grid_view_rounded,
      ),
    ],
  ),
  AdminNavGroup(
    title: 'ANALITIK DAN SISTEM',
    items: [
      AdminNavItem(
        label: 'Laporan & Analitik',
        group: 'Analitik & Sistem',
        route: '/admin/analytics',
        icon: Icons.analytics_outlined,
      ),
      AdminNavItem(
        label: 'Audit Log',
        group: 'Analitik & Sistem',
        route: '/admin/audit-logs',
        icon: Icons.receipt_long_outlined,
      ),
      AdminNavItem(
        label: 'Pengaturan',
        group: 'Analitik & Sistem',
        route: '/admin/settings',
        icon: Icons.settings_outlined,
      ),
    ],
  ),
];

class AdminShell extends ConsumerWidget {
  final String currentLocation;
  final Widget child;

  const AdminShell({
    super.key,
    required this.currentLocation,
    required this.child,
  });

  AdminNavItem? _currentItem() {
    for (final group in kAdminNavGroups) {
      for (final item in group.items) {
        if (currentLocation == item.route || currentLocation.startsWith('${item.route}/')) {
          return item;
        }
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.of(context).size.width;
    final isDesktop = width >= 1100;
    final user = ref.watch(authProvider).user;
    final current = _currentItem();

    Future<void> handleLogout() async {
      await ref.read(authProvider.notifier).logout();
      if (context.mounted) context.go('/login');
    }

    final sidebar = _AdminEnterpriseSidebar(
      currentLocation: currentLocation,
      onNavigate: (route) {
        if (!isDesktop && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
        context.go(route);
      },
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      drawer: isDesktop ? null : Drawer(width: 280, child: sidebar),
      body: Row(
        children: [
          if (isDesktop) SizedBox(width: 274, child: sidebar),
          Expanded(
            child: Column(
              children: [
                // Enterprise Admin Top Bar with Breadcrumb & Quick Logout
                Container(
                  height: 64,
                  padding: EdgeInsets.symmetric(horizontal: isDesktop ? 24 : 14),
                  decoration: const BoxDecoration(
                    color: MajorFitColors.surface,
                    border: Border(bottom: BorderSide(color: MajorFitColors.border)),
                  ),
                  child: Row(
                    children: [
                      if (!isDesktop) ...[
                        Builder(
                          builder: (ctx) => IconButton(
                            onPressed: () => Scaffold.of(ctx).openDrawer(),
                            icon: const Icon(Icons.menu_rounded, color: MajorFitColors.navy),
                            tooltip: 'Buka Navigasi Admin',
                          ),
                        ),
                        const SizedBox(width: 4),
                      ],
                      // Enterprise Breadcrumb
                      Expanded(
                        child: Row(
                          children: [
                            InkWell(
                              onTap: () => context.go('/admin/dashboard'),
                              child: const Text(
                                'Admin Console',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: MajorFitColors.textMuted,
                                ),
                              ),
                            ),
                            if (current != null) ...[
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 8),
                                child: Icon(Icons.chevron_right_rounded, size: 16, color: MajorFitColors.textMuted),
                              ),
                              if (width >= 720) ...[
                                Text(
                                  current.group,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: MajorFitColors.textSecondary,
                                  ),
                                ),
                                const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 8),
                                  child: Icon(Icons.chevron_right_rounded, size: 16, color: MajorFitColors.textMuted),
                                ),
                              ],
                              Flexible(
                                child: Text(
                                  current.label,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: MajorFitColors.navy,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      // Admin account chip
                      if (user != null && width >= 640) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: MajorFitColors.surfaceAlt,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: MajorFitColors.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.verified_user_outlined, size: 16, color: MajorFitColors.navy),
                              const SizedBox(width: 8),
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    user.name,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: MajorFitColors.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    user.email,
                                    style: const TextStyle(fontSize: 11, color: MajorFitColors.textMuted),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      // Explicit Enterprise Logout Button
                      OutlinedButton.icon(
                        onPressed: handleLogout,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: MajorFitColors.error,
                          side: BorderSide(color: MajorFitColors.error.withValues(alpha: 0.35)),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        ),
                        icon: const Icon(Icons.logout_rounded, size: 16),
                        label: const Text('Logout', style: TextStyle(fontSize: 13)),
                      ),
                    ],
                  ),
                ),
                // Enterprise Data-Driven Main Workspace
                Expanded(child: child),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminEnterpriseSidebar extends StatelessWidget {
  final String currentLocation;
  final void Function(String route) onNavigate;

  const _AdminEnterpriseSidebar({
    required this.currentLocation,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: MajorFitColors.navyDark,
      child: Column(
        children: [
          // Enterprise Console Brand Header
          Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
            ),
            child: const MajorFitLogo(darkSurface: true, badgeText: 'ADMIN', iconSize: 34),
          ),
          // Grouped Navigation Tree
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              itemCount: kAdminNavGroups.length,
              itemBuilder: (context, groupIdx) {
                final group = kAdminNavGroups[groupIdx];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        child: Text(
                          group.title,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.45),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.9,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      ...group.items.map((item) {
                        final selected = currentLocation == item.route ||
                            currentLocation.startsWith('${item.route}/');
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Material(
                            color: selected
                                ? MajorFitColors.blue.withValues(alpha: 0.22)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: () => onNavigate(item.route),
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  border: selected
                                      ? Border(
                                          left: BorderSide(color: MajorFitColors.accent, width: 3),
                                        )
                                      : null,
                                ),
                                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                                child: Row(
                                  children: [
                                    Icon(
                                      item.icon,
                                      size: 18,
                                      color: selected ? Colors.white : Colors.white60,
                                    ),
                                    const SizedBox(width: 11),
                                    Expanded(
                                      child: Text(
                                        item.label,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                                          color: selected ? Colors.white : Colors.white70,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                );
              },
            ),
          ),
          // Console Footer Info
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(color: MajorFitColors.success, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'MajorFit Enterprise v1.0',
                    style: TextStyle(color: Colors.white54, fontSize: 11.5),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
