import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';

class StudentDashboardPage extends ConsumerStatefulWidget {
  const StudentDashboardPage({super.key});

  @override
  ConsumerState<StudentDashboardPage> createState() => _StudentDashboardPageState();
}

class _StudentDashboardPageState extends ConsumerState<StudentDashboardPage> {
  Map<String, dynamic>? _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get('/student/dashboard');
      if (!mounted) return;
      setState(() {
        _data = res['data'] as Map<String, dynamic>?;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const LoadingView(message: 'Memuat ringkasan dashboard siswa...');
    if (_error != null) return ErrorStateView(message: _error!, onRetry: _load);
    if (_data == null) {
      return const EmptyStateView(
        icon: Icons.inbox_outlined,
        title: 'Belum Ada Data',
        description: 'Data dashboard tidak tersedia.',
      );
    }

    final student = _data!['student'] as Map<String, dynamic>? ?? {};
    final riasec = _data!['riasec_status'] as Map<String, dynamic>? ?? {};
    final academic = _data!['academic_status'] as Map<String, dynamic>? ?? {};
    final recommendations = _data!['recommendations'] as Map<String, dynamic>?;
    final planner = _data!['career_planner_summary'] as Map<String, dynamic>? ?? {};
    final favorites = _data!['favorites_summary'] as Map<String, dynamic>? ?? {};
    final activities = (_data!['recent_activities'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];

    final riasecDone = riasec['status'] == 'completed';
    final academicDone = academic['status'] == 'completed';
    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth >= 980;
    final horizontalPadding = screenWidth >= 640 ? 24.0 : 16.0;

    return RefreshIndicator(
      onRefresh: _load,
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Hero Welcome Banner — Navy Blue Anchor Identity
            _buildHeroBanner(context, student, riasec, academic, riasecDone, academicDone),
            const SizedBox(height: 22),

            // 4 Distinct Themed Interactive Stat Cards
            _buildThemedStatCards(context, riasec, academic, planner, favorites, riasecDone, academicDone),
            const SizedBox(height: 24),

            // Main Content Layout (2 Columns on Desktop, Stacked on Tablet/Mobile)
            if (isWide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 7,
                    child: Column(
                      children: [
                        _buildRiasecAndAcademicCard(context, riasec, academic),
                        const SizedBox(height: 20),
                        _buildRecommendationsCard(context, recommendations, riasecDone, academicDone),
                      ],
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    flex: 4,
                    child: Column(
                      children: [
                        _buildPlannerCard(context, planner),
                        const SizedBox(height: 20),
                        _buildRecommendedCareersCard(context, recommendations),
                        const SizedBox(height: 20),
                        _buildRecentActivitiesCard(context, activities),
                      ],
                    ),
                  ),
                ],
              )
            else ...[
              _buildRiasecAndAcademicCard(context, riasec, academic),
              const SizedBox(height: 20),
              _buildRecommendationsCard(context, recommendations, riasecDone, academicDone),
              const SizedBox(height: 20),
              _buildPlannerCard(context, planner),
              const SizedBox(height: 20),
              _buildRecommendedCareersCard(context, recommendations),
              const SizedBox(height: 20),
              _buildRecentActivitiesCard(context, activities),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHeroBanner(
    BuildContext context,
    Map<String, dynamic> student,
    Map<String, dynamic> riasec,
    Map<String, dynamic> academic,
    bool riasecDone,
    bool academicDone,
  ) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(MajorFitTheme.radiusLg),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            MajorFitColors.navy,
            Color(0xFF153866),
            Color(0xFF1C4A84),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: MajorFitColors.navy.withValues(alpha: 0.18),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(MajorFitTheme.radiusLg),
        child: Stack(
          children: [
            // Subtle decorative geometric shapes (non-interactive)
            Positioned(
              right: -36,
              top: -42,
              child: IgnorePointer(
                child: Container(
                  width: 190,
                  height: 190,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.05),
                  ),
                ),
              ),
            ),
            Positioned(
              right: 88,
              bottom: -64,
              child: IgnorePointer(
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: MajorFitColors.accent.withValues(alpha: 0.08),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(26),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 20,
                runSpacing: 16,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 660),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            if (student['education_level'] != null)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
                                ),
                                child: Text(
                                  '${student['education_level']} Kelas ${student['grade_level'] ?? '-'}'
                                  '${student['major_track'] != null ? ' • ${student['major_track']}' : ''}',
                                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                                ),
                              ),
                            if (student['school_name'] != null)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                                decoration: BoxDecoration(
                                  color: MajorFitColors.accent.withValues(alpha: 0.22),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: MajorFitColors.accent.withValues(alpha: 0.35)),
                                ),
                                child: Text(
                                  student['school_name'].toString(),
                                  style: const TextStyle(color: Color(0xFFFDE68A), fontSize: 12, fontWeight: FontWeight.w600),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Halo, ${student['name'] ?? 'Siswa'}!',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 27,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          riasecDone && academicDone
                              ? 'Kedua tes utama sudah selesai. Jelajahi rekomendasi jurusan, bandingkan kampus, dan susun rencana kariermu.'
                              : 'Lengkapi Tes Minat RIASEC dan Tes Kemampuan Akademik untuk membuka indeks kecocokan jurusan personal.',
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.82), fontSize: 14, height: 1.5),
                        ),
                      ],
                    ),
                  ),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      if (!riasecDone)
                        FilledButton.icon(
                          onPressed: () => context.go('/student/riasec-test'),
                          style: FilledButton.styleFrom(
                            backgroundColor: MajorFitColors.accent,
                            foregroundColor: MajorFitColors.navyDark,
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                          ),
                          icon: const Icon(Icons.psychology_rounded, size: 18),
                          label: Text(riasec['status'] == 'in_progress' ? 'Lanjutkan Tes RIASEC' : 'Mulai Tes RIASEC'),
                        ),
                      if (!academicDone)
                        FilledButton.icon(
                          onPressed: () => context.go('/student/academic-test'),
                          style: FilledButton.styleFrom(
                            backgroundColor: MajorFitColors.blue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                          ),
                          icon: const Icon(Icons.calculate_rounded, size: 18),
                          label: Text(academic['status'] == 'in_progress' ? 'Lanjutkan Tes Akademik' : 'Mulai Tes Akademik'),
                        ),
                      if (riasecDone && academicDone)
                        FilledButton.icon(
                          onPressed: () => context.go('/student/recommendations'),
                          style: FilledButton.styleFrom(
                            backgroundColor: MajorFitColors.accent,
                            foregroundColor: MajorFitColors.navyDark,
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                          ),
                          icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                          label: const Text('Lihat Rekomendasi Jurusan'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThemedStatCards(
    BuildContext context,
    Map<String, dynamic> riasec,
    Map<String, dynamic> academic,
    Map<String, dynamic> planner,
    Map<String, dynamic> favorites,
    bool riasecDone,
    bool academicDone,
  ) {
    final latestRiasec = riasec['latest_result'] as Map<String, dynamic>?;
    final latestAcad = academic['latest_result'] as Map<String, dynamic>?;
    final plannerProgress = asDouble(planner['progress_percent']);
    final favTotal = asInt(favorites['majors']) + asInt(favorites['careers']) + asInt(favorites['scholarships']);

    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 960 ? 4 : (constraints.maxWidth >= 560 ? 2 : 1);
        final cardWidth = (constraints.maxWidth - (cols - 1) * 14) / cols;

        return Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            // A. Tes Minat RIASEC — Amber / Orange Theme
            SizedBox(
              width: cardWidth,
              child: _ThemedStatCard(
                label: 'Tes Minat RIASEC',
                value: riasecDone
                    ? (latestRiasec?['riasec_code']?.toString() ?? 'Selesai')
                    : (riasec['status'] == 'in_progress' ? 'Berjalan' : 'Belum'),
                statusChip: riasecDone
                    ? 'Selesai'
                    : (riasec['status'] == 'in_progress' ? 'Berjalan' : 'Belum Mulai'),
                helper: riasecDone
                    ? 'Selesai ${formatIsoDate(latestRiasec?['calculated_at']?.toString())}'
                    : 'Klik untuk memulai tes minat',
                icon: Icons.psychology_rounded,
                surfaceStart: MajorFitColors.amberSurface,
                surfaceEnd: MajorFitColors.amberSurfaceEnd.withValues(alpha: 0.65),
                borderColor: MajorFitColors.amberBorder,
                accentColor: MajorFitColors.amberPrimary,
                valueColor: MajorFitColors.amberDeep,
                onTap: () => context.go(riasecDone ? '/student/results' : '/student/riasec-test'),
              ),
            ),

            // B. Tes Kemampuan Akademik — Blue Theme
            SizedBox(
              width: cardWidth,
              child: _ThemedStatCard(
                label: 'Tes Kemampuan Akademik',
                value: academicDone
                    ? asDouble(latestAcad?['overall_score']).toStringAsFixed(1)
                    : (academic['status'] == 'in_progress' ? 'Berjalan' : 'Belum'),
                statusChip: academicDone
                    ? 'Skor / 100'
                    : (academic['status'] == 'in_progress' ? 'Berjalan' : '4 Dimensi'),
                helper: academicDone
                    ? 'Skor keseluruhan dari 100'
                    : 'Numerik, Verbal, Logika, Spasial',
                icon: Icons.calculate_rounded,
                surfaceStart: MajorFitColors.blueSurface,
                surfaceEnd: MajorFitColors.blueSurfaceEnd.withValues(alpha: 0.65),
                borderColor: MajorFitColors.blueBorder,
                accentColor: MajorFitColors.blue,
                valueColor: MajorFitColors.blueDeep,
                onTap: () => context.go(academicDone ? '/student/results' : '/student/academic-test'),
              ),
            ),

            // C. Progress Career Planner — Teal / Mint Theme with Accented Progress Bar
            SizedBox(
              width: cardWidth,
              child: _ThemedStatCard(
                label: 'Progress Career Planner',
                value: '${plannerProgress.toStringAsFixed(0)}%',
                statusChip: '${asInt(planner['total_plans'])} Rencana',
                helper: '${asInt(planner['completed_tasks'])} / ${asInt(planner['total_tasks'])} tugas selesai',
                icon: Icons.event_note_rounded,
                surfaceStart: MajorFitColors.tealSurface,
                surfaceEnd: MajorFitColors.tealSurfaceEnd.withValues(alpha: 0.65),
                borderColor: MajorFitColors.tealBorder,
                accentColor: MajorFitColors.teal,
                valueColor: MajorFitColors.tealDeep,
                progressValue: plannerProgress,
                onTap: () => context.go('/student/career-planner'),
              ),
            ),

            // D. Item Tersimpan (Favorit) — Violet Theme
            SizedBox(
              width: cardWidth,
              child: _ThemedStatCard(
                label: 'Item Tersimpan (Favorit)',
                value: '$favTotal',
                statusChip: 'Tersimpan',
                helper: '${asInt(favorites['majors'])} Jurusan • ${asInt(favorites['careers'])} Profesi • ${asInt(favorites['scholarships'])} Beasiswa',
                icon: Icons.bookmark_rounded,
                surfaceStart: MajorFitColors.violetSurface,
                surfaceEnd: MajorFitColors.violetSurfaceEnd.withValues(alpha: 0.7),
                borderColor: MajorFitColors.violetBorder,
                accentColor: MajorFitColors.violet,
                valueColor: MajorFitColors.violetDeep,
                onTap: () => context.go('/student/favorites'),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildRiasecAndAcademicCard(
    BuildContext context,
    Map<String, dynamic> riasec,
    Map<String, dynamic> academic,
  ) {
    final latestRiasec = riasec['latest_result'] as Map<String, dynamic>?;
    final latestAcademic = academic['latest_result'] as Map<String, dynamic>?;
    final riasecDetails = (latestRiasec?['details'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final topDomains = (latestRiasec?['top_domains'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final academicDetails = (latestAcademic?['details'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];

    return _ThemedPanelCard(
      accentColor: MajorFitColors.navy,
      surfaceStart: MajorFitColors.panelTint,
      surfaceEnd: MajorFitColors.surface,
      borderColor: MajorFitColors.panelBorder,
      headerIcon: Icons.insights_rounded,
      headerIconBg: MajorFitColors.navy,
      title: 'Profil Minat & Kemampuan Terbaru',
      subtitle: 'Visualisasi data aktual dari hasil tes yang telah diselesaikan',
      action: TextButton.icon(
        onPressed: () => context.go('/student/results'),
        style: TextButton.styleFrom(
          foregroundColor: MajorFitColors.blue,
          backgroundColor: MajorFitColors.blueLight,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        icon: const Icon(Icons.history_rounded, size: 16),
        label: const Text('Detail & Riwayat', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
      ),
      child: latestRiasec == null && latestAcademic == null
          ? _buildProfileEmptyState(context)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (latestRiasec != null) ...[
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text(
                        'Kode RIASEC Dominan:',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: MajorFitColors.navy),
                      ),
                      StatusBadge.info(latestRiasec['riasec_code']?.toString() ?? '-', icon: Icons.star_rounded),
                      ...topDomains.map((d) {
                        final code = d['code']?.toString() ?? '';
                        final color = MajorFitColors.riasecColors[code] ?? MajorFitColors.blue;
                        return StatusBadge(
                          label: '${d['name']} (${asDouble(d['score']).toStringAsFixed(0)}%)',
                          color: color,
                        );
                      }),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Clean distraction-free white chart stage
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                    decoration: BoxDecoration(
                      color: MajorFitColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: MajorFitColors.border),
                    ),
                    child: SizedBox(
                      height: 195,
                      child: BarChart(
                        BarChartData(
                          maxY: 100,
                          gridData: FlGridData(
                            show: true,
                            drawVerticalLine: false,
                            horizontalInterval: 25,
                            getDrawingHorizontalLine: (_) => const FlLine(color: MajorFitColors.border, strokeWidth: 1),
                          ),
                          borderData: FlBorderData(show: false),
                          titlesData: FlTitlesData(
                            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 32,
                                interval: 25,
                                getTitlesWidget: (v, _) => Text(
                                  '${v.toInt()}',
                                  style: const TextStyle(fontSize: 11, color: MajorFitColors.textMuted),
                                ),
                              ),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (v, _) {
                                  final idx = v.toInt();
                                  if (idx < 0 || idx >= riasecDetails.length) return const SizedBox.shrink();
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      riasecDetails[idx]['domain_code']?.toString() ?? '',
                                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          barGroups: List.generate(riasecDetails.length, (i) {
                            final d = riasecDetails[i];
                            final code = d['domain_code']?.toString() ?? '';
                            return BarChartGroupData(
                              x: i,
                              barRods: [
                                BarChartRodData(
                                  toY: asDouble(d['normalized_score']),
                                  width: 26,
                                  color: MajorFitColors.riasecColors[code] ?? MajorFitColors.blue,
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                                ),
                              ],
                            );
                          }),
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: MajorFitColors.amberSurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: MajorFitColors.amberBorder),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: MajorFitColors.amberPrimary.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.psychology_outlined, color: MajorFitColors.amberPrimary, size: 18),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Tes Minat RIASEC belum diselesaikan.',
                            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                          ),
                        ),
                        FilledButton(
                          onPressed: () => context.go('/student/riasec-test'),
                          style: FilledButton.styleFrom(backgroundColor: MajorFitColors.amberPrimary),
                          child: const Text('Kerjakan'),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 16),
                if (latestAcademic != null) ...[
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      const Text(
                        'Ringkasan Tes Kemampuan Akademik',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: MajorFitColors.navy),
                      ),
                      StatusBadge.success('Skor: ${asDouble(latestAcademic['overall_score']).toStringAsFixed(1)} / 100'),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: MajorFitColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: MajorFitColors.border),
                    ),
                    child: Column(
                      children: [
                        for (int i = 0; i < academicDetails.length; i++) ...[
                          ScoreProgressBar(
                            label: '${academicDetails[i]['domain_name']} (${academicDetails[i]['domain_code']})',
                            value: asDouble(academicDetails[i]['normalized_score']),
                            color: MajorFitColors.academicColors[academicDetails[i]['domain_code']?.toString()] ?? MajorFitColors.blue,
                          ),
                          if (i < academicDetails.length - 1) const SizedBox(height: 12),
                        ],
                      ],
                    ),
                  ),
                ] else
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: MajorFitColors.blueSurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: MajorFitColors.blueBorder),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: MajorFitColors.blue.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.calculate_outlined, color: MajorFitColors.blue, size: 18),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Tes Kemampuan Akademik belum dikerjakan.',
                            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                          ),
                        ),
                        FilledButton(
                          onPressed: () => context.go('/student/academic-test'),
                          child: const Text('Mulai Tes'),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _buildProfileEmptyState(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            MajorFitColors.blueLight.withValues(alpha: 0.7),
            MajorFitColors.surface,
            MajorFitColors.amberSurface.withValues(alpha: 0.7),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MajorFitColors.panelBorder),
      ),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 82,
                height: 82,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: MajorFitColors.blue.withValues(alpha: 0.08),
                ),
              ),
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [MajorFitColors.navy, MajorFitColors.blue],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: MajorFitColors.blue.withValues(alpha: 0.25),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Icon(Icons.insights_rounded, size: 30, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Belum Ada Hasil Tes',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: MajorFitColors.navy),
          ),
          const SizedBox(height: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: const Text(
              'Anda belum menyelesaikan Tes Minat RIASEC maupun Tes Kemampuan Akademik. Mulai tes pertama untuk melihat grafik profil 6 dimensi minat dan peta kemampuan Anda.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, color: MajorFitColors.textSecondary, height: 1.55),
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              ElevatedButton.icon(
                onPressed: () => context.go('/student/riasec-test'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: MajorFitColors.navy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
                ),
                icon: const Icon(Icons.psychology_rounded, size: 18),
                label: const Text('Mulai Tes Minat RIASEC'),
              ),
              OutlinedButton.icon(
                onPressed: () => context.go('/student/academic-test'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: MajorFitColors.blue,
                  side: const BorderSide(color: MajorFitColors.blueBorder),
                  backgroundColor: MajorFitColors.surface,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                ),
                icon: const Icon(Icons.calculate_outlined, size: 18),
                label: const Text('Tes Kemampuan Akademik'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendationsCard(
    BuildContext context,
    Map<String, dynamic>? recommendations,
    bool riasecDone,
    bool academicDone,
  ) {
    final topMajors = (recommendations?['top_majors'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];

    return _ThemedPanelCard(
      accentColor: MajorFitColors.blue,
      surfaceStart: const Color(0xFFF3F7FF),
      surfaceEnd: MajorFitColors.surface,
      borderColor: MajorFitColors.blueBorder.withValues(alpha: 0.7),
      headerIcon: Icons.auto_awesome_rounded,
      headerIconBg: MajorFitColors.blue,
      title: 'Rekomendasi Jurusan Utama',
      subtitle: recommendations != null
          ? 'Indeks Kecocokan MajorFit (Minat ${asDouble(recommendations['interest_weight']).toStringAsFixed(0)}% • Akademik ${asDouble(recommendations['academic_weight']).toStringAsFixed(0)}%)'
          : 'Dihitung dari kombinasi profil minat RIASEC dan kemampuan akademik',
      action: TextButton.icon(
        onPressed: () => context.go('/student/recommendations'),
        style: TextButton.styleFrom(
          foregroundColor: MajorFitColors.navy,
          backgroundColor: MajorFitColors.surface,
          side: const BorderSide(color: MajorFitColors.panelBorder),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        icon: const Icon(Icons.open_in_new_rounded, size: 15),
        label: const Text('Buka Rekomendasi', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
      ),
      child: topMajors.isEmpty
          ? _buildRecommendationsEmptyState(context, riasecDone, academicDone)
          : Column(
              children: topMajors.map((item) => _RecommendationMajorTile(item: item, onTap: () => context.go('/student/recommendations'))).toList(),
            ),
    );
  }

  Widget _buildRecommendationsEmptyState(BuildContext context, bool riasecDone, bool academicDone) {
    final ready = riasecDone && academicDone;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: MajorFitColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MajorFitColors.blueBorder.withValues(alpha: 0.6)),
      ),
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: ready ? MajorFitColors.successSoft : MajorFitColors.blueLight,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: ready ? MajorFitColors.success.withValues(alpha: 0.35) : MajorFitColors.blueSoft),
            ),
            child: Icon(
              ready ? Icons.auto_awesome_rounded : Icons.route_rounded,
              size: 28,
              color: ready ? MajorFitColors.teal : MajorFitColors.blue,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            ready ? 'Rekomendasi Jurusan Siap Dihitung' : 'Lengkapi Kedua Tes Terlebih Dahulu',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: MajorFitColors.navy),
          ),
          const SizedBox(height: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Text(
              ready
                  ? 'Anda sudah menyelesaikan Tes RIASEC dan Tes Akademik. Hitung indeks kecocokan jurusan MajorFit Anda sekarang.'
                  : 'MajorFit hanya menghasilkan rekomendasi jurusan berbasis data nyata setelah kedua tes utama diselesaikan.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13.5, color: MajorFitColors.textSecondary, height: 1.5),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              StatusBadge(
                label: riasecDone ? 'Tes RIASEC: Selesai' : 'Tes RIASEC: Belum',
                color: riasecDone ? MajorFitColors.tealDeep : MajorFitColors.amberDeep,
                backgroundColor: riasecDone ? MajorFitColors.tealSurfaceEnd : MajorFitColors.amberSurfaceEnd,
                icon: riasecDone ? Icons.check_circle_rounded : Icons.schedule_rounded,
              ),
              StatusBadge(
                label: academicDone ? 'Tes Akademik: Selesai' : 'Tes Akademik: Belum',
                color: academicDone ? MajorFitColors.tealDeep : MajorFitColors.blueDeep,
                backgroundColor: academicDone ? MajorFitColors.tealSurfaceEnd : MajorFitColors.blueSurfaceEnd,
                icon: academicDone ? Icons.check_circle_rounded : Icons.schedule_rounded,
              ),
            ],
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: () => context.go('/student/recommendations'),
            icon: Icon(ready ? Icons.auto_awesome_rounded : Icons.arrow_forward_rounded, size: 18),
            label: Text(ready ? 'Hitung Rekomendasi Sekarang' : 'Ke Halaman Rekomendasi'),
          ),
        ],
      ),
    );
  }

  Widget _buildPlannerCard(BuildContext context, Map<String, dynamic> planner) {
    final upcoming = (planner['upcoming_tasks'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final progress = asDouble(planner['progress_percent']);
    final completed = asInt(planner['completed_tasks']);
    final total = asInt(planner['total_tasks']);

    return _ThemedPanelCard(
      accentColor: MajorFitColors.teal,
      surfaceStart: MajorFitColors.tealSurface,
      surfaceEnd: MajorFitColors.surface,
      borderColor: MajorFitColors.tealBorder,
      headerIcon: Icons.flag_rounded,
      headerIconBg: MajorFitColors.teal,
      title: 'Ringkasan Career Planner',
      action: TextButton(
        onPressed: () => context.go('/student/career-planner'),
        style: TextButton.styleFrom(
          foregroundColor: MajorFitColors.tealDeep,
          backgroundColor: MajorFitColors.tealSurfaceEnd.withValues(alpha: 0.7),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: const Text('Kelola', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: MajorFitColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: MajorFitColors.tealBorder.withValues(alpha: 0.7)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '$completed',
                              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: MajorFitColors.tealDeep),
                            ),
                            TextSpan(
                              text: ' / $total tugas selesai',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: MajorFitColors.textSecondary),
                            ),
                          ],
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusBadge(
                      label: '${progress.toStringAsFixed(0)}%',
                      color: MajorFitColors.tealDeep,
                      backgroundColor: MajorFitColors.tealSurfaceEnd,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: (progress.clamp(0.0, 100.0)) / 100.0,
                    minHeight: 9,
                    backgroundColor: MajorFitColors.tealSurfaceEnd.withValues(alpha: 0.5),
                    valueColor: const AlwaysStoppedAnimation<Color>(MajorFitColors.teal),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (upcoming.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: MajorFitColors.surface.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: MajorFitColors.tealBorder.withValues(alpha: 0.5)),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: MajorFitColors.tealSurfaceEnd,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.checklist_rounded, color: MajorFitColors.teal, size: 22),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Belum Ada Tugas Mendatang',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: MajorFitColors.tealDeep),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Susun target jurusan, jadwal belajar, atau persiapan beasiswa di Career Planner.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12.5, color: MajorFitColors.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => context.go('/student/career-planner'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: MajorFitColors.tealDeep,
                      side: const BorderSide(color: MajorFitColors.tealBorder),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: const Text('Buat Rencana', style: TextStyle(fontSize: 12.5)),
                  ),
                ],
              ),
            )
          else
            ...upcoming.map((t) {
              final priority = t['priority']?.toString() ?? 'medium';
              final barColor = priority == 'high'
                  ? MajorFitColors.error
                  : (priority == 'low' ? MajorFitColors.textMuted : MajorFitColors.teal);
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: MajorFitColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: MajorFitColors.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 4,
                      height: 36,
                      margin: const EdgeInsets.only(top: 2),
                      decoration: BoxDecoration(color: barColor, borderRadius: BorderRadius.circular(4)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t['title']?.toString() ?? '',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: MajorFitColors.textPrimary),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Tenggat: ${t['due_date'] ?? '-'} • ${t['plan_title'] ?? ''}',
                            style: const TextStyle(fontSize: 11.5, color: MajorFitColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildRecommendedCareersCard(BuildContext context, Map<String, dynamic>? recommendations) {
    final careers = (recommendations?['recommended_careers'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];

    return _ThemedPanelCard(
      accentColor: MajorFitColors.violet,
      surfaceStart: MajorFitColors.violetSurface,
      surfaceEnd: MajorFitColors.surface,
      borderColor: MajorFitColors.violetBorder,
      headerIcon: Icons.explore_rounded,
      headerIconBg: MajorFitColors.violet,
      title: 'Rekomendasi Profesi',
      action: TextButton(
        onPressed: () => context.go('/student/careers'),
        style: TextButton.styleFrom(
          foregroundColor: MajorFitColors.violetDeep,
          backgroundColor: MajorFitColors.violetSurfaceEnd.withValues(alpha: 0.75),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: const Text('Eksplorasi', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
      ),
      child: careers.isEmpty
          ? Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: MajorFitColors.surface.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: MajorFitColors.violetBorder.withValues(alpha: 0.55)),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: const BoxDecoration(
                      color: MajorFitColors.violetSurfaceEnd,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.work_outline_rounded, color: MajorFitColors.violet, size: 22),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Eksplorasi Arah Kariermu',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: MajorFitColors.violetDeep),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Rekomendasi profesi tampil otomatis setelah rekomendasi jurusan dihitung. Kamu juga dapat menjelajahi katalog profesi kapan saja.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12.5, color: MajorFitColors.textSecondary, height: 1.45),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => context.go('/student/careers'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: MajorFitColors.violetDeep,
                      side: const BorderSide(color: MajorFitColors.violetBorder),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    ),
                    icon: const Icon(Icons.arrow_forward_rounded, size: 15),
                    label: const Text('Lihat Katalog Profesi', style: TextStyle(fontSize: 12.5)),
                  ),
                ],
              ),
            )
          : Column(
              children: careers.map((c) {
                return _InteractiveCareerRow(
                  title: c['title']?.toString() ?? '-',
                  subtitle: '${c['category'] ?? ''} • Terkait ${c['from_major'] ?? ''}',
                  onTap: () => context.go('/student/careers'),
                );
              }).toList(),
            ),
    );
  }

  Widget _buildRecentActivitiesCard(BuildContext context, List<Map<String, dynamic>> activities) {
    return _ThemedPanelCard(
      accentColor: MajorFitColors.navySoft,
      surfaceStart: const Color(0xFFF7F9FC),
      surfaceEnd: MajorFitColors.surface,
      borderColor: MajorFitColors.panelBorder,
      headerIcon: Icons.timeline_rounded,
      headerIconBg: MajorFitColors.navySoft,
      title: 'Aktivitas Terakhir',
      child: activities.isEmpty
          ? Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: MajorFitColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: MajorFitColors.border),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: const BoxDecoration(
                      color: MajorFitColors.surfaceAlt,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.history_toggle_off_rounded, color: MajorFitColors.navySoft, size: 22),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Belum Ada Aktivitas',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: MajorFitColors.navy),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Riwayat pengerjaan tes dan rekomendasi jurusan Anda akan tercatat otomatis di lini masa ini.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12.5, color: MajorFitColors.textSecondary, height: 1.45),
                  ),
                ],
              ),
            )
          : Column(
              children: List.generate(activities.length, (i) {
                final a = activities[i];
                final isLast = i == activities.length - 1;
                final isRec = a['type'] == 'recommendation';
                final nodeColor = isRec ? MajorFitColors.violet : MajorFitColors.blue;
                final nodeBg = isRec ? MajorFitColors.violetSurfaceEnd : MajorFitColors.blueLight;

                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: 30,
                        child: Column(
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: nodeBg,
                                shape: BoxShape.circle,
                                border: Border.all(color: nodeColor.withValues(alpha: 0.35)),
                              ),
                              child: Icon(
                                isRec ? Icons.auto_awesome_rounded : Icons.fact_check_rounded,
                                size: 14,
                                color: nodeColor,
                              ),
                            ),
                            if (!isLast)
                              Expanded(
                                child: Container(
                                  width: 2,
                                  margin: const EdgeInsets.symmetric(vertical: 4),
                                  color: MajorFitColors.border,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
                          child: Container(
                            padding: const EdgeInsets.all(11),
                            decoration: BoxDecoration(
                              color: MajorFitColors.surface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: MajorFitColors.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  a['title']?.toString() ?? '',
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: MajorFitColors.textPrimary),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  a['subtitle']?.toString() ?? '',
                                  style: const TextStyle(fontSize: 12, color: MajorFitColors.textSecondary),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  formatIsoDate(a['timestamp']?.toString(), withTime: true),
                                  style: const TextStyle(fontSize: 11, color: MajorFitColors.textMuted, fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
    );
  }
}

/// Interactive themed statistic card with soft tinted gradient, decorative accent,
/// smooth hover lift, and optional embedded progress indicator.
class _ThemedStatCard extends StatefulWidget {
  final String label;
  final String value;
  final String statusChip;
  final String helper;
  final IconData icon;
  final Color surfaceStart;
  final Color surfaceEnd;
  final Color borderColor;
  final Color accentColor;
  final Color valueColor;
  final double? progressValue;
  final VoidCallback onTap;

  const _ThemedStatCard({
    required this.label,
    required this.value,
    required this.statusChip,
    required this.helper,
    required this.icon,
    required this.surfaceStart,
    required this.surfaceEnd,
    required this.borderColor,
    required this.accentColor,
    required this.valueColor,
    required this.onTap,
    this.progressValue,
  });

  @override
  State<_ThemedStatCard> createState() => _ThemedStatCardState();
}

class _ThemedStatCardState extends State<_ThemedStatCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _hovered ? -3 : 0, 0),
        constraints: const BoxConstraints(minHeight: 162),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [widget.surfaceStart, widget.surfaceEnd],
          ),
          border: Border.all(
            color: _hovered ? widget.accentColor.withValues(alpha: 0.7) : widget.borderColor.withValues(alpha: 0.85),
            width: _hovered ? 1.4 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: widget.accentColor.withValues(alpha: _hovered ? 0.16 : 0.07),
              blurRadius: _hovered ? 18 : 10,
              offset: Offset(0, _hovered ? 8 : 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: widget.onTap,
              splashColor: widget.accentColor.withValues(alpha: 0.08),
              hoverColor: Colors.transparent,
              child: Stack(
                children: [
                  // Subtle decorative geometric accent shapes (clipped & non-blocking)
                  Positioned(
                    right: -24,
                    top: -24,
                    child: IgnorePointer(
                      child: Container(
                        width: 92,
                        height: 92,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: widget.accentColor.withValues(alpha: 0.08),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 18,
                    bottom: -30,
                    child: IgnorePointer(
                      child: Container(
                        width: 66,
                        height: 66,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: widget.accentColor.withValues(alpha: 0.05),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            AnimatedScale(
                              duration: const Duration(milliseconds: 180),
                              scale: _hovered ? 1.06 : 1.0,
                              child: Container(
                                padding: const EdgeInsets.all(9),
                                decoration: BoxDecoration(
                                  color: widget.accentColor,
                                  borderRadius: BorderRadius.circular(11),
                                  boxShadow: [
                                    BoxShadow(
                                      color: widget.accentColor.withValues(alpha: 0.28),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Icon(widget.icon, color: Colors.white, size: 19),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                widget.label,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: MajorFitColors.textPrimary,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 16,
                              color: _hovered
                                  ? widget.accentColor
                                  : widget.accentColor.withValues(alpha: 0.55),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Flexible(
                              child: Text(
                                widget.value,
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                  color: widget.valueColor,
                                  letterSpacing: -0.6,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.78),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: widget.borderColor.withValues(alpha: 0.8)),
                              ),
                              child: Text(
                                widget.statusChip,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: widget.valueColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (widget.progressValue != null) ...[
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: (widget.progressValue!.clamp(0.0, 100.0)) / 100.0,
                              minHeight: 7,
                              backgroundColor: Colors.white.withValues(alpha: 0.85),
                              valueColor: AlwaysStoppedAnimation<Color>(widget.accentColor),
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Text(
                          widget.helper,
                          style: const TextStyle(
                            fontSize: 12,
                            color: MajorFitColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Non-clickable themed panel card with soft surface tint, accent top-strip,
/// distinct header emblem, and clean contrast for charts/lists/timelines.
class _ThemedPanelCard extends StatelessWidget {
  final Color accentColor;
  final Color surfaceStart;
  final Color surfaceEnd;
  final Color borderColor;
  final IconData headerIcon;
  final Color headerIconBg;
  final String title;
  final String? subtitle;
  final Widget? action;
  final Widget child;

  const _ThemedPanelCard({
    required this.accentColor,
    required this.surfaceStart,
    required this.surfaceEnd,
    required this.borderColor,
    required this.headerIcon,
    required this.headerIconBg,
    required this.title,
    required this.child,
    this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [surfaceStart, surfaceEnd],
          stops: const [0.0, 0.35],
        ),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: MajorFitColors.navy.withValues(alpha: 0.045),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          children: [
            // Subtle top accent bar for clear category character
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: Container(
                height: 3.5,
                color: accentColor,
              ),
            ),
            // Soft corner decorative ring (non-blocking)
            Positioned(
              right: -28,
              top: -28,
              child: IgnorePointer(
                child: Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accentColor.withValues(alpha: 0.05),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: headerIconBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(headerIcon, color: Colors.white, size: 18),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: MajorFitColors.textPrimary,
                                letterSpacing: -0.2,
                              ),
                            ),
                            if (subtitle != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                subtitle!,
                                style: const TextStyle(fontSize: 12.5, color: MajorFitColors.textMuted),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (action != null) ...[
                        const SizedBox(width: 8),
                        action!,
                      ],
                    ],
                  ),
                  const SizedBox(height: 18),
                  child,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Interactive recommendation card item with rank highlight, compatibility level badge,
/// and subtle hover elevation.
class _RecommendationMajorTile extends StatefulWidget {
  final Map<String, dynamic> item;
  final VoidCallback onTap;

  const _RecommendationMajorTile({required this.item, required this.onTap});

  @override
  State<_RecommendationMajorTile> createState() => _RecommendationMajorTileState();
}

class _RecommendationMajorTileState extends State<_RecommendationMajorTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final rank = asInt(widget.item['rank'], 1);
    final score = asDouble(widget.item['final_score']);
    final isTopOne = rank == 1;

    final Color fitColor;
    final Color fitBg;
    final String fitLabel;
    if (score >= 80) {
      fitColor = MajorFitColors.tealDeep;
      fitBg = MajorFitColors.tealSurfaceEnd;
      fitLabel = 'Sangat Cocok';
    } else if (score >= 65) {
      fitColor = MajorFitColors.blue;
      fitBg = MajorFitColors.blueSoft;
      fitLabel = 'Cocok';
    } else {
      fitColor = MajorFitColors.amberDeep;
      fitBg = MajorFitColors.amberSurfaceEnd;
      fitLabel = 'Potensial';
    }

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        margin: const EdgeInsets.only(bottom: 12),
        transform: Matrix4.translationValues(0, _hovered ? -2 : 0, 0),
        decoration: BoxDecoration(
          color: MajorFitColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _hovered
                ? MajorFitColors.blue.withValues(alpha: 0.65)
                : (isTopOne ? MajorFitColors.blueBorder : MajorFitColors.border),
            width: isTopOne || _hovered ? 1.3 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: MajorFitColors.navy.withValues(alpha: _hovered ? 0.08 : 0.03),
              blurRadius: _hovered ? 14 : 8,
              offset: Offset(0, _hovered ? 5 : 2),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: widget.onTap,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: isTopOne
                              ? const LinearGradient(colors: [MajorFitColors.accent, MajorFitColors.amberPrimary])
                              : const LinearGradient(colors: [MajorFitColors.navy, MajorFitColors.navySoft]),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '#$rank',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.item['major_name']?.toString() ?? '-',
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5, color: MajorFitColors.navy),
                            ),
                            Text(
                              '${widget.item['category'] ?? ''} • ${widget.item['field_of_study'] ?? ''}',
                              style: const TextStyle(fontSize: 12, color: MajorFitColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          StatusBadge(
                            label: '${score.toStringAsFixed(1)}%',
                            color: fitColor,
                            backgroundColor: fitBg,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            fitLabel,
                            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: fitColor),
                          ),
                        ],
                      ),
                    ],
                  ),
                  if ((widget.item['reason_summary']?.toString() ?? '').isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      widget.item['reason_summary'].toString(),
                      style: const TextStyle(fontSize: 13, color: MajorFitColors.textSecondary, height: 1.45),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ScoreProgressBar(
                          label: 'Minat',
                          value: asDouble(widget.item['interest_fit_score']),
                          color: MajorFitColors.blue,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ScoreProgressBar(
                          label: 'Akademik',
                          value: asDouble(widget.item['academic_fit_score']),
                          color: MajorFitColors.teal,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InteractiveCareerRow extends StatefulWidget {
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _InteractiveCareerRow({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  State<_InteractiveCareerRow> createState() => _InteractiveCareerRowState();
}

class _InteractiveCareerRowState extends State<_InteractiveCareerRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: _hovered ? MajorFitColors.violetSurfaceEnd.withValues(alpha: 0.45) : MajorFitColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: _hovered ? MajorFitColors.violetBorder : MajorFitColors.border,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: widget.onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: MajorFitColors.violetSurfaceEnd,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(Icons.work_outline_rounded, size: 17, color: MajorFitColors.violet),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: MajorFitColors.textPrimary),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          widget.subtitle,
                          style: const TextStyle(fontSize: 11.5, color: MajorFitColors.textMuted),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: _hovered ? MajorFitColors.violet : MajorFitColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
