import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';

class StudentNavItem {
  final String label;
  final String route;
  final IconData icon;
  final IconData activeIcon;

  const StudentNavItem({
    required this.label,
    required this.route,
    required this.icon,
    required this.activeIcon,
  });
}

const List<StudentNavItem> kStudentNavItems = [
  StudentNavItem(
    label: 'Dashboard',
    route: '/student/dashboard',
    icon: Icons.home_outlined,
    activeIcon: Icons.home_rounded,
  ),
  StudentNavItem(
    label: 'Tes Minat RIASEC',
    route: '/student/riasec-test',
    icon: Icons.psychology_outlined,
    activeIcon: Icons.psychology_rounded,
  ),
  StudentNavItem(
    label: 'Tes Kemampuan Akademik',
    route: '/student/academic-test',
    icon: Icons.calculate_outlined,
    activeIcon: Icons.calculate_rounded,
  ),
  StudentNavItem(
    label: 'Hasil Tes',
    route: '/student/results',
    icon: Icons.assessment_outlined,
    activeIcon: Icons.assessment_rounded,
  ),
  StudentNavItem(
    label: 'Rekomendasi Jurusan',
    route: '/student/recommendations',
    icon: Icons.auto_awesome_outlined,
    activeIcon: Icons.auto_awesome_rounded,
  ),
  StudentNavItem(
    label: 'Eksplorasi Karier',
    route: '/student/careers',
    icon: Icons.work_outline_rounded,
    activeIcon: Icons.work_rounded,
  ),
  StudentNavItem(
    label: 'Universitas',
    route: '/student/universities',
    icon: Icons.account_balance_outlined,
    activeIcon: Icons.account_balance_rounded,
  ),
  StudentNavItem(
    label: 'Beasiswa',
    route: '/student/scholarships',
    icon: Icons.card_giftcard_outlined,
    activeIcon: Icons.card_giftcard_rounded,
  ),
  StudentNavItem(
    label: 'Career Planner',
    route: '/student/career-planner',
    icon: Icons.event_note_outlined,
    activeIcon: Icons.event_note_rounded,
  ),
  StudentNavItem(
    label: 'Favorit',
    route: '/student/favorites',
    icon: Icons.bookmark_border_rounded,
    activeIcon: Icons.bookmark_rounded,
  ),
  StudentNavItem(
    label: 'Profil',
    route: '/student/profile',
    icon: Icons.person_outline_rounded,
    activeIcon: Icons.person_rounded,
  ),
];

final studentNotificationsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final auth = ref.watch(authProvider);
  if (!auth.isAuthenticated || !auth.isStudent) return [];
  try {
    final api = ref.read(apiClientProvider);
    final res = await api.get('/student/dashboard');
    final data = res['data'] as Map<String, dynamic>?;
    final list = data?['notifications'];
    if (list is List) {
      return list.whereType<Map<String, dynamic>>().toList();
    }
    return [];
  } catch (_) {
    return [];
  }
});

class StudentShell extends ConsumerWidget {
  final String currentLocation;
  final Widget child;

  const StudentShell({
    super.key,
    required this.currentLocation,
    required this.child,
  });

  String _currentPageTitle() {
    for (final item in kStudentNavItems) {
      if (currentLocation.startsWith(item.route)) return item.label;
    }
    return 'Portal Siswa MajorFit';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.of(context).size.width;
    final isDesktop = width >= 1024;
    final auth = ref.watch(authProvider);
    final user = auth.user;
    final notificationsAsync = ref.watch(studentNotificationsProvider);

    final sidebar = _StudentSidebar(
      currentLocation: currentLocation,
      onNavigate: (route) {
        if (!isDesktop && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
        context.go(route);
      },
      onLogout: () async {
        await ref.read(authProvider.notifier).logout();
        if (context.mounted) context.go('/login');
      },
    );

    return Scaffold(
      backgroundColor: MajorFitColors.dashboardCanvas,
      drawer: isDesktop ? null : Drawer(width: 276, child: sidebar),
      body: Row(
        children: [
          if (isDesktop) SizedBox(width: 264, child: sidebar),
          Expanded(
            child: Column(
              children: [
                // Student-Centered Friendly Header
                Container(
                  height: 70,
                  padding: EdgeInsets.symmetric(horizontal: isDesktop ? 28 : 16),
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
                            tooltip: 'Buka Menu',
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _currentPageTitle(),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: MajorFitColors.textPrimary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (user != null)
                              Text(
                                user.studentProfile?.schoolName != null
                                    ? '${user.studentProfile!.educationSummary} • ${user.studentProfile!.schoolName}'
                                    : 'Halo, ${user.name} • Semangat merancang masa depan!',
                                style: const TextStyle(fontSize: 12, color: MajorFitColors.textMuted),
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Notifications button
                      notificationsAsync.when(
                        data: (notifs) => PopupMenuButton<String>(
                          tooltip: 'Notifikasi & Pengingat',
                          offset: const Offset(0, 48),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          onSelected: (route) => context.go(route),
                          itemBuilder: (_) {
                            if (notifs.isEmpty) {
                              return const [
                                PopupMenuItem<String>(
                                  enabled: false,
                                  child: Text('Semua agenda & tes sudah terpantau baik.'),
                                ),
                              ];
                            }
                            return notifs.map((n) {
                              final route = n['route']?.toString() ?? '/student/dashboard';
                              return PopupMenuItem<String>(
                                value: route,
                                child: SizedBox(
                                  width: 280,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        n['title']?.toString() ?? 'Pengingat',
                                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        n['message']?.toString() ?? '',
                                        style: const TextStyle(fontSize: 12, color: MajorFitColors.textSecondary),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList();
                          },
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(9),
                                decoration: BoxDecoration(
                                  color: MajorFitColors.surfaceAlt,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.notifications_outlined, size: 20, color: MajorFitColors.navy),
                              ),
                              if (notifs.isNotEmpty)
                                Positioned(
                                  right: -2,
                                  top: -2,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: MajorFitColors.accent,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      '${notifs.length}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        loading: () => const SizedBox.shrink(),
                        error: (_, _) => const SizedBox.shrink(),
                      ),
                      const SizedBox(width: 12),
                      if (user != null)
                        InkWell(
                          onTap: () => context.go('/student/profile'),
                          borderRadius: BorderRadius.circular(24),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: MajorFitColors.blueLight,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: MajorFitColors.blueSoft),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircleAvatar(
                                  radius: 14,
                                  backgroundColor: MajorFitColors.navy,
                                  backgroundImage: user.avatarUrl != null ? NetworkImage(user.avatarUrl!) : null,
                                  child: user.avatarUrl == null
                                      ? Text(
                                          user.initials,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        )
                                      : null,
                                ),
                                if (width >= 600) ...[
                                  const SizedBox(width: 8),
                                  Text(
                                    user.name,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: MajorFitColors.navy,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                // Main Student Content
                Expanded(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1320),
                      child: child,
                    ),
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

class _StudentSidebar extends ConsumerWidget {
  final String currentLocation;
  final void Function(String route) onNavigate;
  final VoidCallback onLogout;

  const _StudentSidebar({
    required this.currentLocation,
    required this.onNavigate,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;

    return Container(
      decoration: const BoxDecoration(
        color: MajorFitColors.surface,
        border: Border(right: BorderSide(color: MajorFitColors.border)),
      ),
      child: Column(
        children: [
          // Brand Header
          Container(
            height: 70,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            alignment: Alignment.centerLeft,
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: MajorFitColors.border)),
            ),
            child: const MajorFitLogo(badgeText: 'SISWA'),
          ),
          // Student Navigation List
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              itemCount: kStudentNavItems.length,
              separatorBuilder: (_, _) => const SizedBox(height: 3),
              itemBuilder: (context, index) {
                final item = kStudentNavItems[index];
                final isSelected = currentLocation == item.route ||
                    currentLocation.startsWith('${item.route}/');

                return Material(
                  color: isSelected ? MajorFitColors.blueLight : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => onNavigate(item.route),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      child: Row(
                        children: [
                          Icon(
                            isSelected ? item.activeIcon : item.icon,
                            size: 20,
                            color: isSelected ? MajorFitColors.blue : MajorFitColors.textSecondary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              item.label,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                color: isSelected ? MajorFitColors.navy : MajorFitColors.textSecondary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isSelected)
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: MajorFitColors.blue,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          // Student Footer Profile & Logout Card
          Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: MajorFitColors.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: MajorFitColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (user != null)
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: MajorFitColors.navy,
                        child: Text(
                          user.initials,
                          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.name,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              user.studentProfile?.educationSummary ?? 'Siswa SMA/SMK',
                              style: const TextStyle(fontSize: 11.5, color: MajorFitColors.textMuted),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: onLogout,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: MajorFitColors.error,
                    side: BorderSide(color: MajorFitColors.error.withValues(alpha: 0.3)),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                  icon: const Icon(Icons.logout_rounded, size: 16),
                  label: const Text('Keluar', style: TextStyle(fontSize: 12.5)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
