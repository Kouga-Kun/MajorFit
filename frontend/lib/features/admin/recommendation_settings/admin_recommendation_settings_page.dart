import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';

class AdminRecommendationSettingsPage extends ConsumerStatefulWidget {
  const AdminRecommendationSettingsPage({super.key});

  @override
  ConsumerState<AdminRecommendationSettingsPage> createState() => _AdminRecommendationSettingsPageState();
}

class _AdminRecommendationSettingsPageState extends ConsumerState<AdminRecommendationSettingsPage> {
  Map<String, dynamic>? _activeConfig;
  List<Map<String, dynamic>> _history = [];
  double _interestWeight = 70;
  final _notesCtrl = TextEditingController();
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get('/admin/recommendation-config');
      final data = res['data'] as Map<String, dynamic>? ?? {};
      final active = data['active_config'] as Map<String, dynamic>?;
      if (!mounted) return;
      setState(() {
        _activeConfig = active;
        _history = (data['history'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        _interestWeight = asDouble(active?['interest_weight'], 70);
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

  Future<void> _saveNewVersion() async {
    final academicWeight = (100 - _interestWeight).roundToDouble();
    setState(() => _saving = true);
    try {
      await ref.read(apiClientProvider).put('/admin/recommendation-config', data: {
        'interest_weight': _interestWeight.roundToDouble(),
        'academic_weight': academicWeight,
        'notes': _notesCtrl.text.trim().isEmpty
            ? 'Pembaruan bobot rekomendasi menjadi ${_interestWeight.round()}% Minat / ${academicWeight.round()}% Akademik'
            : _notesCtrl.text.trim(),
      });
      _notesCtrl.clear();
      if (mounted) {
        showAppSnack(context, 'Versi konfigurasi algoritma baru diaktifkan dan dicatat ke Audit Log.');
      }
      await _load();
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const LoadingView(message: 'Memuat konfigurasi algoritma rekomendasi...');
    if (_error != null) return ErrorStateView(message: _error!, onRetry: _load);

    final academicWeight = 100 - _interestWeight;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: 'Konfigurasi Algoritma Rekomendasi',
            subtitle: 'Atur bobot Interest Fit (RIASEC) dan Academic Fit. Total wajib tepat 100%.',
            action: OutlinedButton.icon(
              onPressed: () => context.go('/admin/major-profiles'),
              icon: const Icon(Icons.grid_view_rounded, size: 18),
              label: const Text('Kelola Profil Kecocokan Jurusan'),
            ),
          ),
          const SizedBox(height: 18),

          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: MajorFitColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: MajorFitColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    StatusBadge.info('Versi Aktif: v${_activeConfig?['version'] ?? 1}'),
                    StatusBadge.neutral('Algoritma: ${_activeConfig?['algorithm_name'] ?? 'majorfit_cosine_attainment_v1'}'),
                    StatusBadge.success('Total Bobot: 100%'),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: MajorFitColors.blueLight, borderRadius: BorderRadius.circular(10)),
                  child: Text(
                    'Rumus Aktif: Indeks Kecocokan MajorFit = (${(_interestWeight / 100).toStringAsFixed(2)} × Interest Fit) + (${(academicWeight / 100).toStringAsFixed(2)} × Academic Fit)\n'
                    'Catatan Penting: Pembaruan konfigurasi akan membuat versi baru yang tercatat pada Audit Log dan TIDAK mengubah hasil rekomendasi historis siswa.',
                    style: const TextStyle(fontSize: 13, color: MajorFitColors.navy, height: 1.5),
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Bobot Kecocokan Minat RIASEC: ${_interestWeight.round()}%', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: MajorFitColors.blue)),
                    Text('Bobot Kecocokan Akademik: ${academicWeight.round()}%', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: MajorFitColors.success)),
                  ],
                ),
                Slider(
                  value: _interestWeight,
                  min: 10,
                  max: 90,
                  divisions: 16,
                  label: '${_interestWeight.round()}% Minat / ${academicWeight.round()}% Akademik',
                  activeColor: MajorFitColors.blue,
                  onChanged: (v) => setState(() => _interestWeight = v.roundToDouble()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _notesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Catatan Perubahan Versi (Audit Log)',
                    hintText: 'Jelaskan alasan akademis/operasional pembaruan bobot...',
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _saving ? null : _saveNewVersion,
                  icon: _saving
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.save_outlined, size: 18),
                  label: const Text('Aktifkan Sebagai Versi Baru'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: MajorFitColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: MajorFitColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeader(title: 'Riwayat Versi Konfigurasi Algoritma'),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Versi')),
                      DataColumn(label: Text('Bobot Minat')),
                      DataColumn(label: Text('Bobot Akademik')),
                      DataColumn(label: Text('Status')),
                      DataColumn(label: Text('Catatan')),
                      DataColumn(label: Text('Waktu')),
                    ],
                    rows: _history.map((h) {
                      return DataRow(cells: [
                        DataCell(Text('v${h['version']}', style: const TextStyle(fontWeight: FontWeight.w700))),
                        DataCell(Text('${asDouble(h['interest_weight']).toStringAsFixed(0)}%')),
                        DataCell(Text('${asDouble(h['academic_weight']).toStringAsFixed(0)}%')),
                        DataCell(h['is_active'] == true ? StatusBadge.success('Aktif') : StatusBadge.neutral('Historis')),
                        DataCell(SizedBox(width: 320, child: Text(h['notes']?.toString() ?? '-', maxLines: 2, overflow: TextOverflow.ellipsis))),
                        DataCell(Text(formatIsoDate(h['created_at']?.toString(), withTime: true), style: const TextStyle(fontSize: 12))),
                      ]);
                    }).toList(),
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
