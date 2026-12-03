import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';

class AdminRiasecPage extends ConsumerStatefulWidget {
  const AdminRiasecPage({super.key});

  @override
  ConsumerState<AdminRiasecPage> createState() => _AdminRiasecPageState();
}

class _AdminRiasecPageState extends ConsumerState<AdminRiasecPage> {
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
      final res = await ref.read(apiClientProvider).get('/admin/assessments', queryParameters: {'type': 'riasec'});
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
    final codeCtrl = TextEditingController(text: existing?['code']?.toString() ?? 'RIASEC_STD');
    final titleCtrl = TextEditingController(text: existing?['title']?.toString() ?? '');
    final descCtrl = TextEditingController(text: existing?['description']?.toString() ?? '');
    final instrCtrl = TextEditingController(text: existing?['instructions']?.toString() ?? '');
    bool isActive = existing?['is_active'] ?? true;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(existing == null ? 'Buat Instrumen Tes RIASEC Baru' : 'Edit Tes RIASEC v${existing['version']}'),
          content: SizedBox(
            width: 500,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (existing == null) ...[
                    TextField(controller: codeCtrl, decoration: const InputDecoration(labelText: 'Kode Tes (mis. RIASEC_STD)')),
                    const SizedBox(height: 12),
                  ],
                  TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Judul Tes RIASEC *')),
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
                  if (existing == null) {
                    await api.post('/admin/assessments', data: {
                      'type': 'riasec',
                      'code': codeCtrl.text.trim(),
                      'title': titleCtrl.text.trim(),
                      'description': descCtrl.text.trim(),
                      'instructions': instrCtrl.text.trim(),
                      'is_active': isActive,
                    });
                  } else {
                    await api.put('/admin/assessments/${existing['id']}', data: {
                      'title': titleCtrl.text.trim(),
                      'description': descCtrl.text.trim(),
                      'instructions': instrCtrl.text.trim(),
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
      if (mounted) showAppSnack(context, 'Konfigurasi Tes RIASEC disimpan.');
      _load();
    }
  }

  Future<void> _cloneNewVersion(int id) async {
    try {
      await ref.read(apiClientProvider).post('/admin/assessments/$id/new-version');
      if (mounted) showAppSnack(context, 'Versi baru tes RIASEC berhasil dibuat. Hasil tes versi lama tetap terjaga.');
      _load();
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _archive(int id) async {
    try {
      await ref.read(apiClientProvider).post('/admin/assessments/$id/archive');
      if (mounted) showAppSnack(context, 'Tes RIASEC diarsipkan.');
      _load();
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const LoadingView(message: 'Memuat manajemen tes RIASEC...');
    if (_error != null) return ErrorStateView(message: _error!, onRetry: _load);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: 'Manajemen Tes Minat RIASEC',
            subtitle: 'Kelola instrumen Likert 6 dimensi RIASEC, versi tes, reverse scoring, dan arsip tanpa mengubah hasil historis siswa',
            action: Wrap(
              spacing: 10,
              children: [
                OutlinedButton.icon(
                  onPressed: () => context.go('/admin/questions'),
                  icon: const Icon(Icons.list_alt_rounded, size: 18),
                  label: const Text('Kelola Bank Pertanyaan'),
                ),
                ElevatedButton.icon(
                  onPressed: () => _openForm(),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Buat Tes RIASEC'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (_assessments.isEmpty)
            EmptyStateView(
              icon: Icons.psychology_outlined,
              title: 'Belum Ada Tes RIASEC',
              description: 'Tambahkan instrumen Tes Minat RIASEC pertama Anda.',
              actionLabel: 'Buat Tes RIASEC',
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
                            StatusBadge.neutral('${asInt(a['questions_count'])} Pernyataan'),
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
                          color: MajorFitColors.riasecColors[code] ?? MajorFitColors.navy,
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
