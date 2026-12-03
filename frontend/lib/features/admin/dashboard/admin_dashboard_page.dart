import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';

class AdminDashboardPage extends ConsumerStatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  ConsumerState<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends ConsumerState<AdminDashboardPage> {
  String _period = '30d';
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
      final res = await ref.read(apiClientProvider).get('/admin/dashboard', queryParameters: {'period': _period});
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
    if (_loading) return const LoadingView(message: 'Memuat statistik operasional dari database...');
    if (_error != null) return ErrorStateView(message: _error!, onRetry: _load);
    if (_data == null) return const EmptyStateView(icon: Icons.analytics_outlined, title: 'Data Tidak Tersedia', description: 'Tidak ada data statistik.');

    final kpis = _data!['kpis'] as Map<String, dynamic>? ?? {};
    final riasecDist = (_data!['riasec_distribution'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final academicAvg = (_data!['academic_averages'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final topRec = (_data!['top_recommended_majors'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final topFav = (_data!['top_favorited_majors'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final trend = (_data!['activity_trend'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final recentAudits = (_data!['recent_admin_activities'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];

    final isWide = MediaQuery.of(context).size.width >= 1040;

    return RefreshIndicator(
      onRefresh: _load,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Enterprise Top Filter Toolbar
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 10,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Ringkasan Operasional MajorFit', style: Theme.of(context).textTheme.headlineSmall),
                    const Text(
                      'Seluruh metrik diambil secara langsung dari database MySQL/API MajorFit',
                      style: TextStyle(fontSize: 12.5, color: MajorFitColors.textMuted),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final p in [('7d', '7 Hari'), ('30d', '30 Hari'), ('90d', '90 Hari'), ('all', 'Semua')])
                      ChoiceChip(
                        label: Text(p.$2),
                        selected: _period == p.$1,
                        onSelected: (_) {
                          setState(() => _period = p.$1);
                          _load();
                        },
                      ),
                    IconButton(
                      tooltip: 'Muat Ulang',
                      onPressed: _load,
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 18),

            // 6 Enterprise KPI Cards
            LayoutBuilder(
              builder: (ctx, c) {
                final cols = c.maxWidth >= 1100 ? 6 : (c.maxWidth >= 700 ? 3 : 2);
                final w = (c.maxWidth - (cols - 1) * 12) / cols;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: w,
                      child: MetricCard(
                        label: 'Total Siswa',
                        value: '${asInt(kpis['total_students'])}',
                        helper: '${asInt(kpis['active_students'])} siswa aktif',
                        icon: Icons.groups_outlined,
                        iconColor: MajorFitColors.navy,
                        onTap: () => context.go('/admin/students'),
                      ),
                    ),
                    SizedBox(
                      width: w,
                      child: MetricCard(
                        label: 'Siswa Aktif',
                        value: '${asInt(kpis['active_students'])}',
                        helper: 'Status akun aktif',
                        icon: Icons.verified_user_outlined,
                        iconColor: MajorFitColors.success,
                      ),
                    ),
                    SizedBox(
                      width: w,
                      child: MetricCard(
                        label: 'Tes RIASEC',
                        value: '${asInt(kpis['riasec_attempts'])}',
                        helper: 'Percobaan periode ini',
                        icon: Icons.psychology_alt_outlined,
                        iconColor: MajorFitColors.blue,
                        onTap: () => context.go('/admin/riasec'),
                      ),
                    ),
                    SizedBox(
                      width: w,
                      child: MetricCard(
                        label: 'Tes Akademik',
                        value: '${asInt(kpis['academic_attempts'])}',
                        helper: 'Percobaan periode ini',
                        icon: Icons.quiz_outlined,
                        iconColor: const Color(0xFF7C3AED),
                        onTap: () => context.go('/admin/academic-tests'),
                      ),
                    ),
                    SizedBox(
                      width: w,
                      child: MetricCard(
                        label: 'Tingkat Selesai',
                        value: '${asDouble(kpis['completion_rate']).toStringAsFixed(1)}%',
                        helper: '${asInt(kpis['completed_attempts'])}/${asInt(kpis['total_attempts'])} tes tuntas',
                        icon: Icons.task_alt_rounded,
                        iconColor: const Color(0xFF0F766E),
                      ),
                    ),
                    SizedBox(
                      width: w,
                      child: MetricCard(
                        label: 'Rekomendasi',
                        value: '${asInt(kpis['total_recommendations'])}',
                        helper: 'Run rekomendasi dibuat',
                        icon: Icons.auto_awesome_outlined,
                        iconColor: MajorFitColors.accentDark,
                        onTap: () => context.go('/admin/recommendation-settings'),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 20),

            // Charts Row: RIASEC Distribution + Academic Averages
            if (isWide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _buildRiasecChart(riasecDist)),
                  const SizedBox(width: 16),
                  Expanded(child: _buildAcademicChart(academicAvg)),
                ],
              )
            else ...[
              _buildRiasecChart(riasecDist),
              const SizedBox(height: 16),
              _buildAcademicChart(academicAvg),
            ],
            const SizedBox(height: 20),

            // Activity Trend Chart
            _buildTrendChart(trend),
            const SizedBox(height: 20),

            // Bottom Tables: Top Recommended Majors + Recent Admin Audit Feed
            if (isWide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 6, child: _buildTopMajorsCard(topRec, topFav)),
                  const SizedBox(width: 16),
                  Expanded(flex: 4, child: _buildRecentAuditCard(recentAudits)),
                ],
              )
            else ...[
              _buildTopMajorsCard(topRec, topFav),
              const SizedBox(height: 16),
              _buildRecentAuditCard(recentAudits),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRiasecChart(List<Map<String, dynamic>> dist) {
    final hasAny = dist.any((d) => asDouble(d['average_score']) > 0);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: MajorFitColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: MajorFitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Distribusi Rata-Rata Skor RIASEC',
            subtitle: 'Rata-rata skor ternormalisasi siswa pada 6 dimensi minat',
          ),
          const SizedBox(height: 18),
          if (!hasAny)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: Text('Belum ada data hasil tes RIASEC pada periode ini.', style: TextStyle(color: MajorFitColors.textMuted))),
            )
          else
            SizedBox(
              height: 210,
              child: BarChart(
                BarChartData(
                  maxY: 100,
                  gridData: FlGridData(show: true, drawVerticalLine: false, horizontalInterval: 25),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 32,
                        interval: 25,
                        getTitlesWidget: (v, _) => Text('${v.toInt()}', style: const TextStyle(fontSize: 11, color: MajorFitColors.textMuted)),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (v, _) {
                          final i = v.toInt();
                          if (i < 0 || i >= dist.length) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(dist[i]['code']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: List.generate(dist.length, (i) {
                    final code = dist[i]['code']?.toString() ?? '';
                    return BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: asDouble(dist[i]['average_score']),
                          width: 24,
                          color: MajorFitColors.riasecColors[code] ?? MajorFitColors.blue,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
                        ),
                      ],
                    );
                  }),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAcademicChart(List<Map<String, dynamic>> avgs) {
    final hasAny = avgs.any((d) => asDouble(d['average_score']) > 0);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: MajorFitColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: MajorFitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Rata-Rata Hasil Tes Akademik',
            subtitle: 'Perbandingan performa siswa di Numerik, Verbal, Logika, Spasial',
          ),
          const SizedBox(height: 18),
          if (!hasAny)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: Text('Belum ada data hasil tes akademik pada periode ini.', style: TextStyle(color: MajorFitColors.textMuted))),
            )
          else
            Column(
              children: avgs.map((d) {
                final code = d['code']?.toString() ?? '';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: ScoreProgressBar(
                    label: '${d['name']} ($code) • ${asInt(d['sample_count'])} hasil',
                    value: asDouble(d['average_score']),
                    color: MajorFitColors.academicColors[code] ?? MajorFitColors.blue,
                    trailingText: '${asDouble(d['average_score']).toStringAsFixed(1)} / 100',
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildTrendChart(List<Map<String, dynamic>> trend) {
    final maxY = trend.fold<double>(
      4,
      (prev, e) {
        final m = [
          asDouble(e['new_students']),
          asDouble(e['test_attempts']),
          asDouble(e['recommendations']),
        ].reduce((a, b) => a > b ? a : b);
        return m > prev ? m + 2 : prev;
      },
    );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: MajorFitColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: MajorFitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            runSpacing: 8,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Tren Aktivitas Pengguna & Pengujian', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  Text('Siswa baru, percobaan tes, dan generasi rekomendasi harian', style: TextStyle(fontSize: 12, color: MajorFitColors.textMuted)),
                ],
              ),
              Wrap(
                spacing: 12,
                children: [
                  StatusBadge(label: 'Siswa Baru', color: MajorFitColors.navy),
                  StatusBadge(label: 'Percobaan Tes', color: MajorFitColors.blue),
                  StatusBadge(label: 'Rekomendasi', color: MajorFitColors.success),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 210,
            child: LineChart(
              LineChartData(
                minY: 0,
                maxY: maxY,
                gridData: FlGridData(show: true, drawVerticalLine: false),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      getTitlesWidget: (v, _) => Text('${v.toInt()}', style: const TextStyle(fontSize: 11, color: MajorFitColors.textMuted)),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      getTitlesWidget: (v, _) {
                        final i = v.toInt();
                        if (i < 0 || i >= trend.length) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(trend[i]['label']?.toString() ?? '', style: const TextStyle(fontSize: 10.5, color: MajorFitColors.textMuted)),
                        );
                      },
                    ),
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    isCurved: true,
                    color: MajorFitColors.navy,
                    barWidth: 2.5,
                    spots: List.generate(trend.length, (i) => FlSpot(i.toDouble(), asDouble(trend[i]['new_students']))),
                  ),
                  LineChartBarData(
                    isCurved: true,
                    color: MajorFitColors.blue,
                    barWidth: 2.5,
                    spots: List.generate(trend.length, (i) => FlSpot(i.toDouble(), asDouble(trend[i]['test_attempts']))),
                  ),
                  LineChartBarData(
                    isCurved: true,
                    color: MajorFitColors.success,
                    barWidth: 2.5,
                    spots: List.generate(trend.length, (i) => FlSpot(i.toDouble(), asDouble(trend[i]['recommendations']))),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopMajorsCard(List<Map<String, dynamic>> topRec, List<Map<String, dynamic>> topFav) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: MajorFitColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: MajorFitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Jurusan Paling Banyak Direkomendasikan (Top 3)',
            action: TextButton(onPressed: () => context.go('/admin/analytics'), child: const Text('Laporan Lengkap')),
          ),
          const SizedBox(height: 12),
          if (topRec.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text('Belum ada data rekomendasi jurusan di database.', style: TextStyle(color: MajorFitColors.textMuted)),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Jurusan')),
                  DataColumn(label: Text('Kategori')),
                  DataColumn(label: Text('Frekuensi Top-3'), numeric: true),
                  DataColumn(label: Text('Rata-Rata Kecocokan'), numeric: true),
                ],
                rows: topRec.map((m) {
                  return DataRow(cells: [
                    DataCell(Text(m['name']?.toString() ?? '-', style: const TextStyle(fontWeight: FontWeight.w600))),
                    DataCell(StatusBadge.neutral(m['category']?.toString() ?? '')),
                    DataCell(Text('${asInt(m['recommendation_count'])}')),
                    DataCell(StatusBadge.info('${asDouble(m['avg_fit_score']).toStringAsFixed(1)}%')),
                  ]);
                }).toList(),
              ),
            ),
          if (topFav.isNotEmpty) ...[
            const Divider(height: 28),
            const Text('Jurusan Paling Banyak Difavoritkan Siswa', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: topFav.map((f) => StatusBadge.success('${f['name']} (${asInt(f['total_saved'])} simpan)')).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRecentAuditCard(List<Map<String, dynamic>> logs) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: MajorFitColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: MajorFitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Aktivitas Administrasi Terbaru',
            action: TextButton(onPressed: () => context.go('/admin/audit-logs'), child: const Text('Audit Log')),
          ),
          const SizedBox(height: 12),
          if (logs.isEmpty)
            const Text('Belum ada catatan audit log.', style: TextStyle(color: MajorFitColors.textMuted))
          else
            ...logs.map((l) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.history_rounded, size: 17, color: MajorFitColors.navy),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l['description']?.toString() ?? '', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500)),
                            Text(
                              '${l['actor_name'] ?? 'Admin'} • ${l['action'] ?? ''} • ${formatIsoDate(l['created_at']?.toString(), withTime: true)}',
                              style: const TextStyle(fontSize: 11, color: MajorFitColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )),
        ],
      ),
    );
  }
}
