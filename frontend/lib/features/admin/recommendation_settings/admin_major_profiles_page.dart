import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';

class AdminMajorProfilesPage extends ConsumerStatefulWidget {
  const AdminMajorProfilesPage({super.key});

  @override
  ConsumerState<AdminMajorProfilesPage> createState() => _AdminMajorProfilesPageState();
}

class _AdminMajorProfilesPageState extends ConsumerState<AdminMajorProfilesPage> {
  List<Map<String, dynamic>> _majors = [];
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
      final res = await ref.read(apiClientProvider).get('/admin/major-profiles');
      if (!mounted) return;
      setState(() {
        _majors = (res['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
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

  Future<void> _editProfile(Map<String, dynamic> major) async {
    final riasec = Map<String, dynamic>.from(major['riasec_profile'] as Map? ?? {});
    final academic = Map<String, dynamic>.from(major['academic_profile'] as Map? ?? {});

    final rVals = {for (final k in ['R', 'I', 'A', 'S', 'E', 'C']) k: asDouble(riasec[k], 50)};
    final aVals = {for (final k in ['NUM', 'VER', 'LOG', 'SPA']) k: asDouble(academic[k], 65)};

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text('Profil Kecocokan — ${major['name']}'),
          content: SizedBox(
            width: 540,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Target Dimensi Minat RIASEC (0–100)', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  for (final k in ['R', 'I', 'A', 'S', 'E', 'C'])
                    Row(
                      children: [
                        SizedBox(width: 46, child: Text(k, style: const TextStyle(fontWeight: FontWeight.w700))),
                        Expanded(
                          child: Slider(
                            value: rVals[k]!.clamp(0, 100),
                            min: 0,
                            max: 100,
                            divisions: 20,
                            onChanged: (v) => setModalState(() => rVals[k] = v.roundToDouble()),
                          ),
                        ),
                        SizedBox(width: 38, child: Text('${rVals[k]!.round()}')),
                      ],
                    ),
                  const Divider(height: 22),
                  const Text('Kebutuhan Kemampuan Akademik (0–100)', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  for (final k in ['NUM', 'VER', 'LOG', 'SPA'])
                    Row(
                      children: [
                        SizedBox(width: 46, child: Text(k, style: const TextStyle(fontWeight: FontWeight.w700))),
                        Expanded(
                          child: Slider(
                            value: aVals[k]!.clamp(0, 100),
                            min: 0,
                            max: 100,
                            divisions: 20,
                            activeColor: MajorFitColors.success,
                            onChanged: (v) => setModalState(() => aVals[k] = v.roundToDouble()),
                          ),
                        ),
                        SizedBox(width: 38, child: Text('${aVals[k]!.round()}')),
                      ],
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () async {
                try {
                  await ref.read(apiClientProvider).put('/admin/majors/${major['id']}/profiles', data: {
                    'riasec_profile': rVals,
                    'academic_profile': aVals,
                  });
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (e) {
                  if (mounted) showAppSnack(context, e.toString(), isError: true);
                }
              },
              child: const Text('Simpan Profil'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      if (mounted) showAppSnack(context, 'Profil kecocokan jurusan berhasil diperbarui dan dicatat di Audit Log.');
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const LoadingView(message: 'Memuat matriks profil kecocokan jurusan...');
    if (_error != null) return ErrorStateView(message: _error!, onRetry: _load);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(
            title: 'Profil Kecocokan Jurusan (Matriks RIASEC & Akademik)',
            subtitle: 'Kalibrasi vektor target RIASEC dan standar kemampuan akademik setiap jurusan untuk perhitungan rekomendasi MajorFit',
          ),
          const SizedBox(height: 18),
          Container(
            decoration: BoxDecoration(
              color: MajorFitColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: MajorFitColors.border),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 18,
                columns: const [
                  DataColumn(label: Text('Jurusan')),
                  DataColumn(label: Text('R'), numeric: true),
                  DataColumn(label: Text('I'), numeric: true),
                  DataColumn(label: Text('A'), numeric: true),
                  DataColumn(label: Text('S'), numeric: true),
                  DataColumn(label: Text('E'), numeric: true),
                  DataColumn(label: Text('C'), numeric: true),
                  DataColumn(label: Text('NUM'), numeric: true),
                  DataColumn(label: Text('VER'), numeric: true),
                  DataColumn(label: Text('LOG'), numeric: true),
                  DataColumn(label: Text('SPA'), numeric: true),
                  DataColumn(label: Text('Aksi')),
                ],
                rows: _majors.map((m) {
                  final r = m['riasec_profile'] as Map? ?? {};
                  final a = m['academic_profile'] as Map? ?? {};
                  return DataRow(cells: [
                    DataCell(Text(m['name']?.toString() ?? '-', style: const TextStyle(fontWeight: FontWeight.w700))),
                    for (final k in ['R', 'I', 'A', 'S', 'E', 'C']) DataCell(Text('${asDouble(r[k]).round()}')),
                    for (final k in ['NUM', 'VER', 'LOG', 'SPA']) DataCell(Text('${asDouble(a[k]).round()}')),
                    DataCell(TextButton(onPressed: () => _editProfile(m), child: const Text('Atur'))),
                  ]);
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
