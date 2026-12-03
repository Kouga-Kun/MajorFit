import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';

class StudentResultsPage extends ConsumerStatefulWidget {
  const StudentResultsPage({super.key});

  @override
  ConsumerState<StudentResultsPage> createState() => _StudentResultsPageState();
}

class _StudentResultsPageState extends ConsumerState<StudentResultsPage> {
  List<Map<String, dynamic>> _results = [];
  Map<String, dynamic> _comparisons = {};
  Map<String, dynamic>? _selected;
  String _filterType = 'all';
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
      final res = await ref.read(apiClientProvider).get('/assessment-history');
      final data = res['data'] as Map<String, dynamic>? ?? {};
      final list = (data['results'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
      final comps = data['comparisons'] is Map<String, dynamic> ? data['comparisons'] as Map<String, dynamic> : <String, dynamic>{};

      if (!mounted) return;
      setState(() {
        _results = list;
        _comparisons = comps;
        _selected = list.isNotEmpty ? list.first : null;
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
    if (_loading) return const LoadingView(message: 'Memuat hasil & riwayat tes...');
    if (_error != null) return ErrorStateView(message: _error!, onRetry: _load);

    final filtered = _filterType == 'all'
        ? _results
        : _results.where((r) => r['assessment_type'] == _filterType).toList();

    if (_results.isEmpty) {
      return EmptyStateView(
        icon: Icons.assessment_outlined,
        title: 'Belum Ada Riwayat Hasil Tes',
        description: 'Selesaikan Tes Minat RIASEC atau Tes Kemampuan Akademik untuk melihat analisis mendalam dan perbandingan perkembangan Anda.',
        actionLabel: 'Mulai Tes Minat RIASEC',
        onAction: () => context.go('/student/riasec-test'),
      );
    }

    final isWide = MediaQuery.of(context).size.width >= 980;
    final activeResult = (_selected != null && filtered.any((e) => e['id'] == _selected!['id']))
        ? _selected
        : (filtered.isNotEmpty ? filtered.first : null);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: 'Hasil Tes & Riwayat Percobaan',
            subtitle: 'Setiap percobaan tersimpan terpisah beserta versi instrumen yang digunakan',
            action: Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Semua'),
                  selected: _filterType == 'all',
                  onSelected: (_) => setState(() => _filterType = 'all'),
                ),
                ChoiceChip(
                  label: const Text('RIASEC'),
                  selected: _filterType == 'riasec',
                  onSelected: (_) => setState(() => _filterType = 'riasec'),
                ),
                ChoiceChip(
                  label: const Text('Akademik'),
                  selected: _filterType == 'academic',
                  onSelected: (_) => setState(() => _filterType = 'academic'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          if (_comparisons.isNotEmpty) ...[
            _buildComparisonBanner(),
            const SizedBox(height: 18),
          ],

          if (isWide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 4, child: _buildHistoryList(filtered, activeResult)),
                const SizedBox(width: 20),
                Expanded(flex: 7, child: activeResult != null ? _buildDetailPanel(activeResult) : const SizedBox.shrink()),
              ],
            )
          else ...[
            _buildHistoryList(filtered, activeResult),
            const SizedBox(height: 18),
            if (activeResult != null) _buildDetailPanel(activeResult),
          ],
        ],
      ),
    );
  }

  Widget _buildComparisonBanner() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: MajorFitColors.blueLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: MajorFitColors.blueSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.compare_arrows_rounded, color: MajorFitColors.blue, size: 20),
              SizedBox(width: 8),
              Text('Perbandingan Percobaan Terbaru vs Sebelumnya', style: TextStyle(fontWeight: FontWeight.w700, color: MajorFitColors.navy)),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: _comparisons.entries.map((e) {
              final type = e.key == 'riasec' ? 'RIASEC' : 'Akademik';
              final c = e.value as Map<String, dynamic>;
              final delta = asDouble(c['overall_delta']);
              final sign = delta >= 0 ? '+' : '';
              return StatusBadge(
                label: '$type: $sign${delta.toStringAsFixed(1)} poin dibanding percobaan sebelumnya',
                color: delta >= 0 ? const Color(0xFF047857) : MajorFitColors.accentDark,
                backgroundColor: Colors.white,
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryList(List<Map<String, dynamic>> items, Map<String, dynamic>? active) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: MajorFitColors.surface,
        borderRadius: BorderRadius.circular(MajorFitTheme.radiusMd),
        border: Border.all(color: MajorFitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Riwayat Tes (${items.length})', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 12),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text('Tidak ada hasil tes untuk filter ini.', style: TextStyle(color: MajorFitColors.textMuted)),
            )
          else
            ...items.map((r) {
              final isSelected = active?['id'] == r['id'];
              final isRiasec = r['assessment_type'] == 'riasec';
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => setState(() => _selected = r),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isSelected ? MajorFitColors.blueLight : MajorFitColors.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: isSelected ? MajorFitColors.blue : MajorFitColors.border),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: isRiasec ? MajorFitColors.navy : MajorFitColors.blue,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Icon(
                            isRiasec ? Icons.psychology_rounded : Icons.calculate_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                r['assessment_title']?.toString() ?? (isRiasec ? 'Tes RIASEC' : 'Tes Akademik'),
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'v${r['assessment_version'] ?? 1} • ${formatIsoDate(r['calculated_at']?.toString(), withTime: true)}',
                                style: const TextStyle(fontSize: 11.5, color: MajorFitColors.textMuted),
                              ),
                            ],
                          ),
                        ),
                        StatusBadge.info(
                          isRiasec
                              ? (r['riasec_code']?.toString() ?? '-')
                              : asDouble(r['overall_score']).toStringAsFixed(1),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildDetailPanel(Map<String, dynamic> result) {
    final isRiasec = result['assessment_type'] == 'riasec';
    final details = (result['details'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final interpretation = result['interpretation'] as Map<String, dynamic>? ?? {};

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: MajorFitColors.surface,
        borderRadius: BorderRadius.circular(MajorFitTheme.radiusMd),
        border: Border.all(color: MajorFitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(result['assessment_title']?.toString() ?? 'Detail Hasil Tes', style: Theme.of(context).textTheme.titleLarge),
                  Text(
                    'Diselesaikan pada ${formatIsoDate(result['calculated_at']?.toString(), withTime: true)} • Instrumen v${result['assessment_version']}',
                    style: const TextStyle(fontSize: 12.5, color: MajorFitColors.textMuted),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: MajorFitColors.navy,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Text(
                      isRiasec ? 'Kode RIASEC' : 'Skor Total',
                      style: const TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                    Text(
                      isRiasec
                          ? (result['riasec_code']?.toString() ?? '-')
                          : asDouble(result['overall_score']).toStringAsFixed(1),
                      style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: MajorFitColors.background, borderRadius: BorderRadius.circular(10), border: Border.all(color: MajorFitColors.border)),
            child: Text(result['summary']?.toString() ?? '', style: const TextStyle(fontSize: 13.5, height: 1.5)),
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 210,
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
                      getTitlesWidget: (v, _) => Text('${v.toInt()}', style: const TextStyle(fontSize: 11, color: MajorFitColors.textMuted)),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (v, _) {
                        final idx = v.toInt();
                        if (idx < 0 || idx >= details.length) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(details[idx]['domain_code']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: List.generate(details.length, (i) {
                  final d = details[i];
                  final code = d['domain_code']?.toString() ?? '';
                  final color = isRiasec
                      ? (MajorFitColors.riasecColors[code] ?? MajorFitColors.blue)
                      : (MajorFitColors.academicColors[code] ?? MajorFitColors.blue);
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: asDouble(d['normalized_score']),
                        width: 28,
                        color: color,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text('Rincian Skor per Dimensi', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 12),
          ...details.map((d) {
            final code = d['domain_code']?.toString() ?? '';
            final color = isRiasec
                ? (MajorFitColors.riasecColors[code] ?? MajorFitColors.blue)
                : (MajorFitColors.academicColors[code] ?? MajorFitColors.blue);
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ScoreProgressBar(
                    label: '#${d['rank']} ${d['domain_name']} ($code)',
                    value: asDouble(d['normalized_score']),
                    color: color,
                  ),
                  if (d['interpretation'] != null) ...[
                    const SizedBox(height: 4),
                    Text(d['interpretation'].toString(), style: const TextStyle(fontSize: 12.5, color: MajorFitColors.textSecondary)),
                  ],
                ],
              ),
            );
          }),
          if (isRiasec && interpretation['recommended_environments'] is List) ...[
            const Divider(height: 28),
            const Text('Lingkungan Belajar & Kerja yang Sesuai', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: (interpretation['recommended_environments'] as List)
                  .map((env) => StatusBadge.info(env.toString()))
                  .toList(),
            ),
          ],
          if (!isRiasec) ...[
            const Divider(height: 28),
            if (interpretation['strong_areas'] is List && (interpretation['strong_areas'] as List).isNotEmpty) ...[
              const Text('Kategori Kemampuan Kuat', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: Color(0xFF047857))),
              const SizedBox(height: 8),
              ...(interpretation['strong_areas'] as List).whereType<Map<String, dynamic>>().map((a) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text('• ${a['name']} (${asDouble(a['score']).toStringAsFixed(0)}): ${a['note']}', style: const TextStyle(fontSize: 13)),
                  )),
              const SizedBox(height: 12),
            ],
            if (interpretation['improvement_areas'] is List && (interpretation['improvement_areas'] as List).isNotEmpty) ...[
              const Text('Area yang Dapat Ditingkatkan', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: MajorFitColors.accentDark)),
              const SizedBox(height: 8),
              ...(interpretation['improvement_areas'] as List).whereType<Map<String, dynamic>>().map((a) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text('• ${a['name']} (${asDouble(a['score']).toStringAsFixed(0)}): ${a['note']}', style: const TextStyle(fontSize: 13)),
                  )),
            ],
          ],
          const SizedBox(height: 20),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: () => context.go('/student/recommendations'),
              icon: const Icon(Icons.auto_awesome_rounded, size: 18),
              label: const Text('Lihat Rekomendasi Jurusan'),
            ),
          ),
        ],
      ),
    );
  }
}
