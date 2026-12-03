import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';

class AdminAnalyticsPage extends ConsumerStatefulWidget {
  const AdminAnalyticsPage({super.key});

  @override
  ConsumerState<AdminAnalyticsPage> createState() => _AdminAnalyticsPageState();
}

class _AdminAnalyticsPageState extends ConsumerState<AdminAnalyticsPage> {
  String _period = '30d';
  Map<String, dynamic>? _report;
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
      final res = await ref.read(apiClientProvider).get('/admin/analytics', queryParameters: {'period': _period});
      if (!mounted) return;
      setState(() {
        _report = res['data'] as Map<String, dynamic>?;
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
    if (_loading) return const LoadingView(message: 'Menyusun laporan dan analitik dari database...');
    if (_error != null) return ErrorStateView(message: _error!, onRetry: _load);
    if (_report == null) return const EmptyStateView(icon: Icons.analytics_outlined, title: 'Kosong', description: 'Belum ada data analitik.');

    final kpis = _report!['kpis'] as Map<String, dynamic>? ?? {};
    final completion = _report!['test_completion_breakdown'] as Map<String, dynamic>? ?? {};
    final byGrade = (_report!['students_by_grade'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final byLevel = (_report!['students_by_level'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final riasec = (_report!['riasec_distribution'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final academic = (_report!['academic_averages'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final topRec = (_report!['top_recommended_majors'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final topCareers = (_report!['top_favorited_careers'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final topSchol = (_report!['top_favorited_scholarships'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: 'Laporan & Analitik Platform',
            subtitle: 'Statistik pengguna, tingkat penyelesaian tes, distribusi RIASEC & akademik, jurusan/profesi/beasiswa populer',
            action: Wrap(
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
              ],
            ),
          ),
          const SizedBox(height: 18),

          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              SizedBox(
                width: 340,
                child: _card(
                  title: 'Demografi Siswa',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Total Terdaftar: ${asInt(kpis['total_students'])} siswa (${asInt(kpis['active_students'])} aktif)', style: const TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 10),
                      const Text('Per Jenjang:', style: TextStyle(fontSize: 12.5, color: MajorFitColors.textMuted)),
                      const SizedBox(height: 6),
                      Wrap(spacing: 8, runSpacing: 6, children: byLevel.map((r) => StatusBadge.info('${r['education_level']}: ${r['total']}')).toList()),
                      const SizedBox(height: 12),
                      const Text('Per Kelas:', style: TextStyle(fontSize: 12.5, color: MajorFitColors.textMuted)),
                      const SizedBox(height: 6),
                      Wrap(spacing: 8, runSpacing: 6, children: byGrade.map((r) => StatusBadge.neutral('Kelas ${r['grade_level']}: ${r['total']}')).toList()),
                    ],
                  ),
                ),
              ),
              SizedBox(
                width: 340,
                child: _card(
                  title: 'Penyelesaian Tes',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ScoreProgressBar(
                        label: 'Tingkat Penyelesaian Keseluruhan',
                        value: asDouble(kpis['completion_rate']),
                        color: MajorFitColors.success,
                      ),
                      const SizedBox(height: 14),
                      Text('RIASEC: ${asInt(completion['riasec_completed'])} selesai dari ${asInt(completion['riasec_total'])} percobaan'),
                      const SizedBox(height: 6),
                      Text('Akademik: ${asInt(completion['academic_completed'])} selesai dari ${asInt(completion['academic_total'])} percobaan'),
                      const SizedBox(height: 6),
                      Text('Rekomendasi Dihasilkan: ${asInt(kpis['total_recommendations'])} run'),
                    ],
                  ),
                ),
              ),
              SizedBox(
                width: 340,
                child: _card(
                  title: 'Distribusi Dominan RIASEC',
                  child: Column(
                    children: riasec.map((r) {
                      final code = r['code']?.toString() ?? '';
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: ScoreProgressBar(
                          label: '$code (${r['name']}) • ${asInt(r['dominant_count'])} dominan',
                          value: asDouble(r['average_score']),
                          color: MajorFitColors.riasecColors[code] ?? MajorFitColors.blue,
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          _card(
            title: 'Distribusi Kemampuan Akademik',
            child: Wrap(
              spacing: 18,
              runSpacing: 12,
              children: academic.map((a) {
                final code = a['code']?.toString() ?? '';
                return SizedBox(
                  width: 240,
                  child: ScoreProgressBar(
                    label: '${a['name']} ($code)',
                    value: asDouble(a['average_score']),
                    color: MajorFitColors.academicColors[code] ?? MajorFitColors.navy,
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 18),

          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              SizedBox(
                width: 360,
                child: _card(
                  title: 'Jurusan Populer (Direkomendasikan)',
                  child: topRec.isEmpty
                      ? const Text('Belum ada data.', style: TextStyle(color: MajorFitColors.textMuted))
                      : Column(
                          children: topRec.map((m) => ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: Text(m['name']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.w600)),
                                subtitle: Text(m['category']?.toString() ?? ''),
                                trailing: StatusBadge.info('${asInt(m['recommendation_count'])}x • ${asDouble(m['avg_fit_score']).toStringAsFixed(0)}%'),
                              )).toList(),
                        ),
                ),
              ),
              SizedBox(
                width: 340,
                child: _card(
                  title: 'Profesi Paling Diminati (Favorit)',
                  child: topCareers.isEmpty
                      ? const Text('Belum ada profesi difavoritkan.', style: TextStyle(color: MajorFitColors.textMuted))
                      : Column(
                          children: topCareers.map((c) => ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: Text(c['title']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.w600)),
                                subtitle: Text(c['category']?.toString() ?? ''),
                                trailing: StatusBadge.success('${asInt(c['total_saved'])} simpan'),
                              )).toList(),
                        ),
                ),
              ),
              SizedBox(
                width: 340,
                child: _card(
                  title: 'Beasiswa Paling Banyak Disimpan',
                  child: topSchol.isEmpty
                      ? const Text('Belum ada beasiswa difavoritkan.', style: TextStyle(color: MajorFitColors.textMuted))
                      : Column(
                          children: topSchol.map((s) => ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: Text(s['name']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.w600)),
                                subtitle: Text(s['provider']?.toString() ?? ''),
                                trailing: StatusBadge.warning('${asInt(s['total_saved'])} simpan'),
                              )).toList(),
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _card({required String title, required Widget child}) {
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
          Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
