import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';

class AdminAcademicPage extends ConsumerStatefulWidget {
  const AdminAcademicPage({super.key});

  @override
  ConsumerState<AdminAcademicPage> createState() => _AdminAcademicPageState();
}

class _AdminAcademicPageState extends ConsumerState<AdminAcademicPage> {
  List<Map<String, dynamic>> _assessments = [];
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
      final res = await ref.read(apiClientProvider).get('/admin/assessments', queryParameters: {'type': 'academic'});
      if (!mounted) return;
      setState(() {
        _assessments = (res['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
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

  Future<void> _openForm({Map<String, dynamic>? existing}) async {
    final codeCtrl = TextEditingController(text: existing?['code']?.toString() ?? 'ACADEMIC_STD');
    final titleCtrl = TextEditingController(text: existing?['title']?.toString() ?? '');
    final descCtrl = TextEditingController(text: existing?['description']?.toString() ?? '');
    final instrCtrl = TextEditingController(text: existing?['instructions']?.toString() ?? '');
    final durCtrl = TextEditingController(text: (existing?['duration_minutes'] ?? 30).toString());
    bool isActive = existing?['is_active'] ?? true;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(existing == null ? 'Buat Tes Kemampuan Akademik Baru' : 'Edit Tes Akademik v${existing['version']}'),
          content: SizedBox(
            width: 500,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (existing == null) ...[
                    TextField(controller: codeCtrl, decoration: const InputDecoration(labelText: 'Kode Tes (mis. ACADEMIC_STD)')),
                    const SizedBox(height: 12),
                  ],
                  TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Judul Tes Akademik *')),
                  const SizedBox(height: 12),
                  TextField(
                    controller: durCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Batas Durasi (Menit) *'),
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: descCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Deskripsi')),
                  const SizedBox(height: 12),
                  TextField(controller: instrCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Petunjuk Pengerjaan')),
                  const SizedBox(height: 10),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Aktif untuk siswa'),
                    value: isActive,
                    onChanged: (v) => setModalState(() => isActive = v),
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
                  final api = ref.read(apiClientProvider);
                  final duration = int.tryParse(durCtrl.text.trim()) ?? 30;
                  if (existing == null) {
                    await api.post('/admin/assessments', data: {
                      'type': 'academic',
                      'code': codeCtrl.text.trim(),
                      'title': titleCtrl.text.trim(),
                      'description': descCtrl.text.trim(),
                      'instructions': instrCtrl.text.trim(),
                      'duration_minutes': duration,
                      'is_active': isActive,
                    });
                  } else {
                    await api.put('/admin/assessments/${existing['id']}', data: {
                      'title': titleCtrl.text.trim(),
                      'description': descCtrl.text.trim(),
                      'instructions': instrCtrl.text.trim(),
                      'duration_minutes': duration,
                      'is_active': isActive,
                    });
                  }
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (e) {
                  if (mounted) showAppSnack(context, e.toString(), isError: true);
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      if (mounted) showAppSnack(context, 'Tes Kemampuan Akademik disimpan.');
      _load();
    }
  }

  Future<void> _cloneNewVersion(int id) async {
    try {
      await ref.read(apiClientProvider).post('/admin/assessments/$id/new-version');
      if (mounted) showAppSnack(context, 'Versi baru Tes Akademik berhasil dibuat.');
      _load();
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _archive(int id) async {
    try {
      await ref.read(apiClientProvider).post('/admin/assessments/$id/archive');
      if (mounted) showAppSnack(context, 'Tes Akademik diarsipkan.');
      _load();
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const LoadingView(message: 'Memuat manajemen tes akademik...');
    if (_error != null) return ErrorStateView(message: _error!, onRetry: _load);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: 'Manajemen Tes Kemampuan Akademik',
            subtitle: 'Kelola tes pilihan ganda (Numerik, Verbal, Logika, Spasial), durasi pengerjaan, versi tes, dan kunci jawaban server-side',
            action: Wrap(
              spacing: 10,
              children: [
                OutlinedButton.icon(
                  onPressed: () => context.go('/admin/questions'),
                  icon: const Icon(Icons.list_alt_rounded, size: 18),
                  label: const Text('Kelola Soal & Kunci'),
                ),
                ElevatedButton.icon(
                  onPressed: () => _openForm(),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Buat Tes Akademik'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (_assessments.isEmpty)
            EmptyStateView(
              icon: Icons.quiz_outlined,
              title: 'Belum Ada Tes Akademik',
              description: 'Buat instrumen Tes Kemampuan Akademik pertama Anda.',
              actionLabel: 'Buat Tes Akademik',
              onAction: () => _openForm(),
            )
          else
            ..._assessments.map((a) {
              final domains = (a['domains'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
              final active = a['is_active'] == true && a['archived_at'] == null;
              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: MajorFitColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: active ? MajorFitColors.blue.withValues(alpha: 0.4) : MajorFitColors.border),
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
                        Wrap(
                          spacing: 8,
                          children: [
                            StatusBadge.info('${a['code']} • v${a['version']}'),
                            active ? StatusBadge.success('Aktif') : StatusBadge.neutral('Arsip / Nonaktif'),
                            StatusBadge.warning('${a['duration_minutes'] ?? 30} Menit', icon: Icons.timer_outlined),
                            StatusBadge.neutral('${asInt(a['questions_count'])} Soal'),
                            StatusBadge.neutral('${asInt(a['results_count'])} Hasil Siswa'),
                          ],
                        ),
                        Wrap(
                          spacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => _openForm(existing: a),
                              icon: const Icon(Icons.edit_outlined, size: 16),
                              label: const Text('Edit'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => _cloneNewVersion(asInt(a['id'])),
                              icon: const Icon(Icons.copy_all_rounded, size: 16),
                              label: const Text('Versi Baru'),
                            ),
                            if (active)
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(foregroundColor: MajorFitColors.error),
                                onPressed: () => _archive(asInt(a['id'])),
                                icon: const Icon(Icons.archive_outlined, size: 16),
                                label: const Text('Arsipkan'),
                              ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(a['title']?.toString() ?? '', style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700)),
                    if (a['description'] != null) ...[
                      const SizedBox(height: 4),
                      Text(a['description'].toString(), style: const TextStyle(fontSize: 13, color: MajorFitColors.textSecondary)),
                    ],
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: domains.map((d) {
                        final code = d['code']?.toString() ?? '';
                        return StatusBadge(
                          label: '$code — ${d['name']} (bobot ${d['weight']})',
                          color: MajorFitColors.academicColors[code] ?? MajorFitColors.navy,
                        );
                      }).toList(),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}
