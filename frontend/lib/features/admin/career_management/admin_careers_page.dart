import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';

class AdminCareersPage extends ConsumerStatefulWidget {
  const AdminCareersPage({super.key});

  @override
  ConsumerState<AdminCareersPage> createState() => _AdminCareersPageState();
}

class _AdminCareersPageState extends ConsumerState<AdminCareersPage> {
  List<Map<String, dynamic>> _careers = [];
  List<Map<String, dynamic>> _allMajors = [];
  String _search = '';
  int? _majorFilter;
  int _page = 1;
  int _lastPage = 1;
  int _total = 0;
  bool _loading = true;
  String? _error;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = ref.read(apiClientProvider);
      final res = await api.get('/admin/careers', queryParameters: {
        'page': _page,
        'per_page': 20,
        if (_search.isNotEmpty) 'search': _search,
        if (_majorFilter != null) 'major_id': _majorFilter,
      });
      final mRes = _allMajors.isEmpty ? await api.get('/admin/majors', queryParameters: {'per_page': 50}) : null;
      final meta = res['meta'] as Map<String, dynamic>? ?? {};
      if (!mounted) return;
      setState(() {
        _careers = (res['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        if (mRes != null) {
          _allMajors = (mRes['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        }
        _page = asInt(meta['current_page'], 1);
        _lastPage = asInt(meta['last_page'], 1);
        _total = asInt(meta['total'], _careers.length);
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
    final titleCtrl = TextEditingController(text: existing?['title']?.toString() ?? '');
    final catCtrl = TextEditingController(text: existing?['category']?.toString() ?? '');
    final descCtrl = TextEditingController(text: existing?['description']?.toString() ?? '');
    final eduCtrl = TextEditingController(text: existing?['education_requirements']?.toString() ?? '');
    final outlookCtrl = TextEditingController(text: existing?['growth_outlook']?.toString() ?? '');
    final respCtrl = TextEditingController(text: ((existing?['responsibilities'] as List?) ?? []).map((e) => e.toString()).join(', '));
    final skillsCtrl = TextEditingController(text: ((existing?['required_skills'] as List?) ?? []).map((e) => e.toString()).join(', '));
    final pathCtrl = TextEditingController(text: ((existing?['career_path'] as List?) ?? []).map((e) => e.toString()).join(', '));

    final selectedMajorIds = <int>{
      ...((existing?['majors'] as List?) ?? []).whereType<Map<String, dynamic>>().map((m) => asInt(m['id'])),
    };

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(existing == null ? 'Tambah Profesi Baru' : 'Edit Profesi: ${existing['title']}'),
          content: SizedBox(
            width: 580,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Nama Profesi *')),
                  const SizedBox(height: 12),
                  TextField(controller: catCtrl, decoration: const InputDecoration(labelText: 'Kategori Profesi *')),
                  const SizedBox(height: 12),
                  TextField(controller: descCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Deskripsi Pekerjaan *')),
                  const SizedBox(height: 12),
                  TextField(controller: respCtrl, decoration: const InputDecoration(labelText: 'Tanggung Jawab (pisahkan koma)')),
                  const SizedBox(height: 12),
                  TextField(controller: skillsCtrl, decoration: const InputDecoration(labelText: 'Keterampilan Dibutuhkan (pisahkan koma)')),
                  const SizedBox(height: 12),
                  TextField(controller: eduCtrl, decoration: const InputDecoration(labelText: 'Pendidikan Relevan')),
                  const SizedBox(height: 12),
                  TextField(controller: pathCtrl, decoration: const InputDecoration(labelText: 'Jalur Karier (pisahkan koma)')),
                  const SizedBox(height: 12),
                  TextField(controller: outlookCtrl, decoration: const InputDecoration(labelText: 'Prospek Pengembangan')),
                  if (_allMajors.isNotEmpty) ...[
                    const Divider(height: 22),
                    const Text('Hubungkan Jurusan Terkait', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _allMajors.map((m) {
                        final id = asInt(m['id']);
                        return FilterChip(
                          label: Text(m['name']?.toString() ?? '', style: const TextStyle(fontSize: 12)),
                          selected: selectedMajorIds.contains(id),
                          onSelected: (v) => setModalState(() => v ? selectedMajorIds.add(id) : selectedMajorIds.remove(id)),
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
                    'title': titleCtrl.text.trim(),
                    'category': catCtrl.text.trim(),
                    'description': descCtrl.text.trim(),
                    'education_requirements': eduCtrl.text.trim(),
                    'growth_outlook': outlookCtrl.text.trim(),
                    'responsibilities': respCtrl.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
                    'required_skills': skillsCtrl.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
                    'career_path': pathCtrl.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
                    'major_ids': selectedMajorIds.toList(),
                  };
                  if (existing == null) {
                    await api.post('/admin/careers', data: payload);
                  } else {
                    await api.put('/admin/careers/${existing['id']}', data: payload);
                  }
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (e) {
                  if (mounted) showAppSnack(context, e.toString(), isError: true);
                }
              },
              child: const Text('Simpan Profesi'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      if (mounted) showAppSnack(context, 'Data profesi berhasil disimpan.');
      _load();
    }
  }

  Future<void> _archive(int id) async {
    try {
      await ref.read(apiClientProvider).delete('/admin/careers/$id');
      if (mounted) showAppSnack(context, 'Profesi diarsipkan.');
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
            title: 'Manajemen Profesi & Karier',
            subtitle: 'Total $_total profesi • Kelola daftar profesi, keterampilan, jalur pengembangan karier, dan keterhubungannya dengan jurusan',
            action: ElevatedButton.icon(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Tambah Profesi'),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(
                width: 300,
                child: TextField(
                  decoration: const InputDecoration(hintText: 'Cari profesi atau jurusan...', prefixIcon: Icon(Icons.search_rounded, size: 20)),
                  onChanged: (v) {
                    _search = v.trim();
                    _debounce?.cancel();
                    _debounce = Timer(const Duration(milliseconds: 300), () {
                      if (mounted) {
                        _page = 1;
                        _load();
                      }
                    });
                  },
                ),
              ),
              SizedBox(
                width: 260,
                child: DropdownButtonFormField<int?>(
                  initialValue: _majorFilter,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Filter Jurusan'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Semua Jurusan', maxLines: 1, overflow: TextOverflow.ellipsis)),
                    ..._allMajors.map((m) => DropdownMenuItem(
                          value: asInt(m['id']),
                          child: Text(m['name']?.toString() ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
                        )),
                  ],
                  onChanged: (v) {
                    setState(() {
                      _majorFilter = v;
                      _page = 1;
                    });
                    _load();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_loading)
            const LoadingView(message: 'Memuat data profesi...')
          else if (_error != null)
            ErrorStateView(message: _error!, onRetry: _load)
          else ...[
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
                    DataColumn(label: Text('Profesi')),
                    DataColumn(label: Text('Kategori')),
                    DataColumn(label: Text('Jurusan Terkait')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Aksi')),
                  ],
                  rows: _careers.map((c) {
                    final majors = (c['majors'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
                    return DataRow(cells: [
                      DataCell(Text(c['title']?.toString() ?? '-', style: const TextStyle(fontWeight: FontWeight.w700))),
                      DataCell(StatusBadge.info(c['category']?.toString() ?? '')),
                      DataCell(SizedBox(
                        width: 280,
                        child: Text(majors.map((m) => m['name']).join(', '), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5)),
                      )),
                      DataCell(c['is_active'] == true ? StatusBadge.success('Aktif') : StatusBadge.neutral('Nonaktif')),
                      DataCell(Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(icon: const Icon(Icons.edit_outlined, size: 18), onPressed: () => _openForm(existing: c)),
                          IconButton(icon: const Icon(Icons.archive_outlined, size: 18, color: MajorFitColors.error), onPressed: () => _archive(asInt(c['id']))),
                        ],
                      )),
                    ]);
                  }).toList(),
                ),
              ),
            ),
            if (_lastPage > 1) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: MajorFitColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: MajorFitColors.border),
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    Text('Halaman $_page dari $_lastPage (Total $_total Profesi)', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton(
                          onPressed: _page > 1
                              ? () {
                                  setState(() => _page--);
                                  _load();
                                }
                              : null,
                          child: const Text('Sebelumnya'),
                        ),
                        FilledButton(
                          onPressed: _page < _lastPage
                              ? () {
                                  setState(() => _page++);
                                  _load();
                                }
                              : null,
                          child: const Text('Berikutnya'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
