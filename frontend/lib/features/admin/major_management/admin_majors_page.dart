import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';

class AdminMajorsPage extends ConsumerStatefulWidget {
  const AdminMajorsPage({super.key});

  @override
  ConsumerState<AdminMajorsPage> createState() => _AdminMajorsPageState();
}

class _AdminMajorsPageState extends ConsumerState<AdminMajorsPage> {
  List<Map<String, dynamic>> _majors = [];
  List<Map<String, dynamic>> _allCareers = [];
  String _search = '';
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
      final res = await api.get('/admin/majors', queryParameters: {
        'per_page': 50,
        if (_search.isNotEmpty) 'search': _search,
      });
      final carRes = await api.get('/admin/careers', queryParameters: {'per_page': 200});
      if (!mounted) return;
      setState(() {
        _majors = (res['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        _allCareers = (carRes['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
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
    final nameCtrl = TextEditingController(text: existing?['name']?.toString() ?? '');
    final catCtrl = TextEditingController(text: existing?['category']?.toString() ?? 'SAINTEK');
    final fieldCtrl = TextEditingController(text: existing?['field_of_study']?.toString() ?? '');
    final shortCtrl = TextEditingController(text: existing?['short_description']?.toString() ?? '');
    final descCtrl = TextEditingController(text: existing?['description']?.toString() ?? '');
    final outlookCtrl = TextEditingController(text: existing?['career_outlook']?.toString() ?? '');
    final coursesCtrl = TextEditingController(
      text: ((existing?['core_courses'] as List?) ?? []).map((e) => e.toString()).join(', '),
    );
    final compsCtrl = TextEditingController(
      text: ((existing?['required_competencies'] as List?) ?? []).map((e) => e.toString()).join(', '),
    );

    final riasecMap = existing?['riasec_profile'] is Map
        ? Map<String, dynamic>.from(existing!['riasec_profile'] as Map)
        : <String, dynamic>{};
    final acadMap = existing?['academic_profile'] is Map
        ? Map<String, dynamic>.from(existing!['academic_profile'] as Map)
        : <String, dynamic>{};

    final riasecCtrls = {
      for (final k in ['R', 'I', 'A', 'S', 'E', 'C'])
        k: TextEditingController(text: asDouble(riasecMap[k], 50).toStringAsFixed(0)),
    };
    final acadCtrls = {
      for (final k in ['NUM', 'VER', 'LOG', 'SPA'])
        k: TextEditingController(text: asDouble(acadMap[k], 70).toStringAsFixed(0)),
    };

    final selectedCareerIds = <int>{
      ...((existing?['careers'] as List?) ?? []).whereType<Map<String, dynamic>>().map((c) => asInt(c['id'])),
    };

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(existing == null ? 'Tambah Jurusan Baru' : 'Edit Jurusan: ${existing['name']}'),
          content: SizedBox(
            width: 620,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama Jurusan *')),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: TextField(controller: catCtrl, decoration: const InputDecoration(labelText: 'Kategori (SAINTEK/SOSHUM/Interdisipliner) *'))),
                      const SizedBox(width: 12),
                      Expanded(child: TextField(controller: fieldCtrl, decoration: const InputDecoration(labelText: 'Bidang Keilmuan *'))),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: shortCtrl, decoration: const InputDecoration(labelText: 'Ringkasan Singkat')),
                  const SizedBox(height: 12),
                  TextField(controller: descCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Deskripsi Lengkap *')),
                  const SizedBox(height: 12),
                  TextField(controller: coursesCtrl, decoration: const InputDecoration(labelText: 'Mata Kuliah Inti (pisahkan koma)')),
                  const SizedBox(height: 12),
                  TextField(controller: compsCtrl, decoration: const InputDecoration(labelText: 'Kompetensi Utama (pisahkan koma)')),
                  const SizedBox(height: 12),
                  TextField(controller: outlookCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Prospek Karier')),
                  const Divider(height: 24),
                  const Text('Profil Target RIASEC (0–100)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: ['R', 'I', 'A', 'S', 'E', 'C'].map((k) {
                      return SizedBox(
                        width: 88,
                        child: TextField(
                          controller: riasecCtrls[k],
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(labelText: k),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  const Text('Kebutuhan Kemampuan Akademik (0–100)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: ['NUM', 'VER', 'LOG', 'SPA'].map((k) {
                      return SizedBox(
                        width: 120,
                        child: TextField(
                          controller: acadCtrls[k],
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(labelText: k),
                        ),
                      );
                    }).toList(),
                  ),
                  if (_allCareers.isNotEmpty) ...[
                    const Divider(height: 24),
                    const Text('Hubungkan Profesi Terkait', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _allCareers.map((c) {
                        final id = asInt(c['id']);
                        final sel = selectedCareerIds.contains(id);
                        return FilterChip(
                          label: Text(c['title']?.toString() ?? '', style: const TextStyle(fontSize: 12)),
                          selected: sel,
                          onSelected: (v) => setModalState(() {
                            if (v) {
                              selectedCareerIds.add(id);
                            } else {
                              selectedCareerIds.remove(id);
                            }
                          }),
                        );
                      }).toList(),
                    ),
                  ],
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
                  final payload = {
                    'name': nameCtrl.text.trim(),
                    'category': catCtrl.text.trim(),
                    'field_of_study': fieldCtrl.text.trim(),
                    'short_description': shortCtrl.text.trim(),
                    'description': descCtrl.text.trim(),
                    'career_outlook': outlookCtrl.text.trim(),
                    'core_courses': coursesCtrl.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
                    'required_competencies': compsCtrl.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
                    'career_ids': selectedCareerIds.toList(),
                    'riasec_profile': {
                      for (final k in ['R', 'I', 'A', 'S', 'E', 'C']) k: double.tryParse(riasecCtrls[k]!.text.trim()) ?? 50,
                    },
                    'academic_profile': {
                      for (final k in ['NUM', 'VER', 'LOG', 'SPA']) k: double.tryParse(acadCtrls[k]!.text.trim()) ?? 65,
                    },
                  };
                  if (existing == null) {
                    await api.post('/admin/majors', data: payload);
                  } else {
                    await api.put('/admin/majors/${existing['id']}', data: payload);
                  }
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (e) {
                  if (mounted) showAppSnack(context, e.toString(), isError: true);
                }
              },
              child: const Text('Simpan Jurusan'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      if (mounted) showAppSnack(context, 'Data jurusan berhasil disimpan.');
      _load();
    }
  }

  Future<void> _archive(int id) async {
    try {
      await ref.read(apiClientProvider).delete('/admin/majors/$id');
      if (mounted) showAppSnack(context, 'Jurusan diarsipkan.');
      _load();
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: 'Manajemen Jurusan',
            subtitle: 'Kelola katalog jurusan, profil RIASEC, kebutuhan kemampuan akademik, dan keterkaitan profesi',
            action: ElevatedButton.icon(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Tambah Jurusan'),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: 320,
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Cari nama jurusan atau bidang...',
                prefixIcon: Icon(Icons.search_rounded, size: 20),
              ),
              onChanged: (v) {
                _search = v;
                _load();
              },
            ),
          ),
          const SizedBox(height: 16),
          if (_loading)
            const LoadingView(message: 'Memuat daftar jurusan...')
          else if (_error != null)
            ErrorStateView(message: _error!, onRetry: _load)
          else if (_majors.isEmpty)
            const EmptyStateView(icon: Icons.school_outlined, title: 'Belum Ada Jurusan', description: 'Tambahkan data jurusan pertama Anda.')
          else
            Container(
              decoration: BoxDecoration(
                color: MajorFitColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: MajorFitColors.border),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('Jurusan')),
                    DataColumn(label: Text('Kategori')),
                    DataColumn(label: Text('Top RIASEC')),
                    DataColumn(label: Text('Target Akademik')),
                    DataColumn(label: Text('Relasi')),
                    DataColumn(label: Text('Aksi')),
                  ],
                  rows: _majors.map((m) {
                    final rMap = m['riasec_profile'] is Map ? Map<String, dynamic>.from(m['riasec_profile'] as Map) : <String, dynamic>{};
                    final aMap = m['academic_profile'] is Map ? Map<String, dynamic>.from(m['academic_profile'] as Map) : <String, dynamic>{};
                    final rSorted = rMap.entries.toList()..sort((a, b) => asDouble(b.value).compareTo(asDouble(a.value)));
                    final rSummary = rSorted.take(3).map((e) => '${e.key}:${asDouble(e.value).toStringAsFixed(0)}').join(' ');
                    final aSummary = ['NUM', 'VER', 'LOG', 'SPA'].map((k) => '$k:${asDouble(aMap[k]).toStringAsFixed(0)}').join(' ');

                    return DataRow(cells: [
                      DataCell(Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(m['name']?.toString() ?? '-', style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text(m['field_of_study']?.toString() ?? '', style: const TextStyle(fontSize: 11.5, color: MajorFitColors.textMuted)),
                        ],
                      )),
                      DataCell(StatusBadge.neutral(m['category']?.toString() ?? '')),
                      DataCell(Text(rSummary, style: const TextStyle(fontFamily: 'monospace', fontSize: 12))),
                      DataCell(Text(aSummary, style: const TextStyle(fontFamily: 'monospace', fontSize: 11.5))),
                      DataCell(Text('${asInt(m['careers_count'])} Profesi • ${asInt(m['study_programs_count'])} Prodi', style: const TextStyle(fontSize: 12))),
                      DataCell(Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(icon: const Icon(Icons.edit_outlined, size: 18), onPressed: () => _openForm(existing: m)),
                          IconButton(icon: const Icon(Icons.archive_outlined, size: 18, color: MajorFitColors.error), onPressed: () => _archive(asInt(m['id']))),
                        ],
                      )),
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
