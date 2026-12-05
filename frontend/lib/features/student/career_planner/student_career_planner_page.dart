import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';

class StudentCareerPlannerPage extends ConsumerStatefulWidget {
  const StudentCareerPlannerPage({super.key});

  @override
  ConsumerState<StudentCareerPlannerPage> createState() => _StudentCareerPlannerPageState();
}

class _StudentCareerPlannerPageState extends ConsumerState<StudentCareerPlannerPage> {
  List<Map<String, dynamic>> _plans = [];
  List<Map<String, dynamic>> _majors = [];
  List<Map<String, dynamic>> _careers = [];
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
      final api = ref.read(apiClientProvider);
      final plansRes = await api.get('/career-plans');
      final majorsRes = await api.get('/majors', queryParameters: {'per_page': 50});
      final careersRes = await api.get('/careers', queryParameters: {'per_page': 200});

      if (!mounted) return;
      setState(() {
        _plans = (plansRes['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        _majors = (majorsRes['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        _careers = (careersRes['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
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

  Future<void> _openPlanDialog({Map<String, dynamic>? existing}) async {
    final titleCtrl = TextEditingController(text: existing?['title']?.toString() ?? '');
    final descCtrl = TextEditingController(text: existing?['description']?.toString() ?? '');
    final dateCtrl = TextEditingController(text: existing?['target_date']?.toString() ?? '');
    String planType = existing?['plan_type']?.toString() ?? 'education';
    String status = existing?['status']?.toString() ?? 'active';
    int? majorId = existing?['target_major_id'] != null ? asInt(existing!['target_major_id']) : null;
    int? careerId = existing?['target_career_id'] != null ? asInt(existing!['target_career_id']) : null;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(existing == null ? 'Buat Rencana Pendidikan / Karier' : 'Edit Rencana'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Judul Rencana *'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: planType,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Jenis Tujuan'),
                          items: const [
                            DropdownMenuItem(value: 'education', child: Text('Pendidikan')),
                            DropdownMenuItem(value: 'career', child: Text('Karier')),
                          ],
                          onChanged: (v) => setModalState(() => planType = v ?? 'education'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: status,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Status'),
                          items: const [
                            DropdownMenuItem(value: 'active', child: Text('Aktif')),
                            DropdownMenuItem(value: 'paused', child: Text('Dijeda')),
                            DropdownMenuItem(value: 'completed', child: Text('Selesai')),
                          ],
                          onChanged: (v) => setModalState(() => status = v ?? 'active'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int?>(
                    initialValue: majorId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Target Jurusan (Opsional)'),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('— Tidak dipilih —', overflow: TextOverflow.ellipsis)),
                      ..._majors.map((m) => DropdownMenuItem(value: asInt(m['id']), child: Text(m['name']?.toString() ?? '', overflow: TextOverflow.ellipsis))),
                    ],
                    onChanged: (v) => setModalState(() => majorId = v),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int?>(
                    initialValue: careerId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Target Profesi (Opsional)'),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('— Tidak dipilih —', overflow: TextOverflow.ellipsis)),
                      ..._careers.map((c) => DropdownMenuItem(value: asInt(c['id']), child: Text(c['title']?.toString() ?? '', overflow: TextOverflow.ellipsis))),
                    ],
                    onChanged: (v) => setModalState(() => careerId = v),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: dateCtrl,
                    decoration: const InputDecoration(labelText: 'Target Tanggal (YYYY-MM-DD)', hintText: '2027-06-30'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Catatan / Deskripsi'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () async {
                if (titleCtrl.text.trim().length < 3) {
                  showAppSnack(context, 'Judul rencana minimal 3 karakter.', isError: true);
                  return;
                }
                try {
                  final api = ref.read(apiClientProvider);
                  final payload = {
                    'title': titleCtrl.text.trim(),
                    'plan_type': planType,
                    'status': status,
                    'target_major_id': majorId,
                    'target_career_id': careerId,
                    'target_date': dateCtrl.text.trim().isEmpty ? null : dateCtrl.text.trim(),
                    'description': descCtrl.text.trim().isEmpty ? null : descCtrl.text.trim(),
                  };
                  if (existing == null) {
                    await api.post('/career-plans', data: payload);
                  } else {
                    await api.put('/career-plans/${existing['id']}', data: payload);
                  }
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (e) {
                  if (mounted) showAppSnack(context, e.toString(), isError: true);
                }
              },
              child: const Text('Simpan Rencana'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      if (mounted) showAppSnack(context, 'Rencana berhasil disimpan.');
      _load();
    }
  }

  Future<void> _deletePlan(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Rencana?'),
        content: const Text('Seluruh langkah/tugas di dalam rencana ini akan ikut terhapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: MajorFitColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await ref.read(apiClientProvider).delete('/career-plans/$id');
      if (mounted) showAppSnack(context, 'Rencana dihapus.');
      _load();
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _openTaskDialog(int planId, {Map<String, dynamic>? existing}) async {
    final titleCtrl = TextEditingController(text: existing?['title']?.toString() ?? '');
    final notesCtrl = TextEditingController(text: existing?['notes']?.toString() ?? '');
    final dueCtrl = TextEditingController(text: existing?['due_date']?.toString() ?? '');
    String priority = existing?['priority']?.toString() ?? 'medium';
    String status = existing?['status']?.toString() ?? 'todo';

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(existing == null ? 'Tambah Langkah / Tugas' : 'Edit Tugas'),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Nama Tugas *')),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: priority,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Prioritas'),
                        items: const [
                          DropdownMenuItem(value: 'low', child: Text('Rendah')),
                          DropdownMenuItem(value: 'medium', child: Text('Sedang')),
                          DropdownMenuItem(value: 'high', child: Text('Tinggi')),
                        ],
                        onChanged: (v) => setModalState(() => priority = v ?? 'medium'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: status,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Status'),
                        items: const [
                          DropdownMenuItem(value: 'todo', child: Text('Belum Mulai')),
                          DropdownMenuItem(value: 'in_progress', child: Text('Dikerjakan')),
                          DropdownMenuItem(value: 'done', child: Text('Selesai')),
                        ],
                        onChanged: (v) => setModalState(() => status = v ?? 'todo'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(controller: dueCtrl, decoration: const InputDecoration(labelText: 'Deadline (YYYY-MM-DD)', hintText: '2027-01-30')),
                const SizedBox(height: 12),
                TextField(controller: notesCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Catatan')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () async {
                if (titleCtrl.text.trim().length < 2) return;
                try {
                  final api = ref.read(apiClientProvider);
                  final payload = {
                    'title': titleCtrl.text.trim(),
                    'priority': priority,
                    'status': status,
                    'due_date': dueCtrl.text.trim().isEmpty ? null : dueCtrl.text.trim(),
                    'notes': notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
                  };
                  if (existing == null) {
                    await api.post('/career-plans/$planId/tasks', data: payload);
                  } else {
                    await api.put('/career-plan-tasks/${existing['id']}', data: payload);
                  }
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (e) {
                  if (mounted) showAppSnack(context, e.toString(), isError: true);
                }
              },
              child: const Text('Simpan Tugas'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) _load();
  }

  Future<void> _cycleTaskStatus(Map<String, dynamic> task) async {
    final current = task['status']?.toString() ?? 'todo';
    final next = current == 'done' ? 'todo' : 'done';
    try {
      await ref.read(apiClientProvider).put('/career-plan-tasks/${task['id']}', data: {'status': next});
      _load();
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _deleteTask(int taskId) async {
    try {
      await ref.read(apiClientProvider).delete('/career-plan-tasks/$taskId');
      _load();
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const LoadingView(message: 'Memuat Career Planner...');
    if (_error != null) return ErrorStateView(message: _error!, onRetry: _load);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: 'Career Planner Pribadi',
            subtitle: 'Susun tujuan pendidikan dan karier, tentukan prioritas, deadline, dan pantau progres langkah Anda',
            action: ElevatedButton.icon(
              onPressed: () => _openPlanDialog(),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Buat Rencana Baru'),
            ),
          ),
          const SizedBox(height: 20),
          if (_plans.isEmpty)
            EmptyStateView(
              icon: Icons.event_note_outlined,
              title: 'Belum Ada Rencana Karier',
              description: 'Buat rencana pertama Anda seperti menentukan jurusan kuliah, persiapan ujian masuk, atau mencari beasiswa.',
              actionLabel: 'Buat Rencana Pertama',
              onAction: () => _openPlanDialog(),
            )
          else
            ..._plans.map((plan) {
              final planId = asInt(plan['id']);
              final tasks = (plan['tasks'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
              final major = plan['target_major'] as Map<String, dynamic>?;
              final career = plan['target_career'] as Map<String, dynamic>?;

              return Container(
                margin: const EdgeInsets.only(bottom: 18),
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: MajorFitColors.surface,
                  borderRadius: BorderRadius.circular(MajorFitTheme.radiusMd),
                  border: Border.all(color: MajorFitColors.border),
                  boxShadow: MajorFitTheme.subtleShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  StatusBadge.info(plan['plan_type'] == 'career' ? 'Tujuan Karier' : 'Tujuan Pendidikan'),
                                  StatusBadge(
                                    label: plan['status'] == 'completed' ? 'Selesai' : (plan['status'] == 'paused' ? 'Dijeda' : 'Aktif'),
                                    color: plan['status'] == 'completed' ? const Color(0xFF047857) : MajorFitColors.navy,
                                  ),
                                  if (major != null) StatusBadge.neutral('Jurusan: ${major['name']}'),
                                  if (career != null) StatusBadge.neutral('Profesi: ${career['title']}'),
                                  if (plan['target_date'] != null) StatusBadge.warning('Target: ${plan['target_date']}'),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(plan['title']?.toString() ?? '', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                              if (plan['description'] != null) ...[
                                const SizedBox(height: 4),
                                Text(plan['description'].toString(), style: const TextStyle(fontSize: 13, color: MajorFitColors.textSecondary)),
                              ],
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Edit Rencana',
                          onPressed: () => _openPlanDialog(existing: plan),
                          icon: const Icon(Icons.edit_outlined, size: 20),
                        ),
                        IconButton(
                          tooltip: 'Hapus Rencana',
                          onPressed: () => _deletePlan(planId),
                          icon: const Icon(Icons.delete_outline_rounded, size: 20, color: MajorFitColors.error),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    ScoreProgressBar(
                      label: 'Progres: ${asInt(plan['completed_tasks'])} / ${asInt(plan['total_tasks'])} langkah selesai',
                      value: asDouble(plan['progress_percent']),
                      color: MajorFitColors.success,
                    ),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Daftar Langkah & Tugas', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                        TextButton.icon(
                          onPressed: () => _openTaskDialog(planId),
                          icon: const Icon(Icons.add_task_rounded, size: 16),
                          label: const Text('Tambah Tugas'),
                        ),
                      ],
                    ),
                    if (tasks.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text('Belum ada tugas. Tambahkan langkah konkret untuk mencapai tujuan ini.', style: TextStyle(fontSize: 13, color: MajorFitColors.textMuted)),
                      )
                    else
                      ...tasks.map((t) {
                        final done = t['status'] == 'done';
                        final priority = t['priority']?.toString() ?? 'medium';
                        return Container(
                          margin: const EdgeInsets.only(top: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: done ? MajorFitColors.background : MajorFitColors.surface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: MajorFitColors.border),
                          ),
                          child: Row(
                            children: [
                              Checkbox(
                                value: done,
                                activeColor: MajorFitColors.success,
                                onChanged: (_) => _cycleTaskStatus(t),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      t['title']?.toString() ?? '',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        decoration: done ? TextDecoration.lineThrough : null,
                                        color: done ? MajorFitColors.textMuted : MajorFitColors.textPrimary,
                                      ),
                                    ),
                                    if (t['notes'] != null)
                                      Text(t['notes'].toString(), style: const TextStyle(fontSize: 12, color: MajorFitColors.textSecondary)),
                                    if (t['due_date'] != null)
                                      Text('Tenggat: ${t['due_date']}', style: const TextStyle(fontSize: 11.5, color: MajorFitColors.textMuted)),
                                  ],
                                ),
                              ),
                              StatusBadge(
                                label: priority == 'high' ? 'Tinggi' : (priority == 'low' ? 'Rendah' : 'Sedang'),
                                color: priority == 'high'
                                    ? MajorFitColors.error
                                    : (priority == 'low' ? MajorFitColors.textMuted : MajorFitColors.accentDark),
                              ),
                              IconButton(
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                onPressed: () => _openTaskDialog(planId, existing: t),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close_rounded, size: 18, color: MajorFitColors.error),
                                onPressed: () => _deleteTask(asInt(t['id'])),
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}
