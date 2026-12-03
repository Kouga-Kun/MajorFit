import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';

class AdminUniversitiesPage extends ConsumerStatefulWidget {
  const AdminUniversitiesPage({super.key});

  @override
  ConsumerState<AdminUniversitiesPage> createState() => _AdminUniversitiesPageState();
}

class _AdminUniversitiesPageState extends ConsumerState<AdminUniversitiesPage> {
  List<Map<String, dynamic>> _universities = [];
  List<Map<String, dynamic>> _majors = [];
  String _search = '';
  String? _typeFilter;
  int _page = 1;
  int _lastPage = 1;
  int _total = 0;
  bool _loading = true;
  String? _error;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _loadMajors();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _loadMajors() async {
    try {
      final mRes = await ref.read(apiClientProvider).get('/admin/majors', queryParameters: {'per_page': 50});
      if (!mounted) return;
      setState(() {
        _majors = (mRes['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
      });
    } catch (_) {}
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get('/admin/universities', queryParameters: {
        'page': _page,
        'per_page': 15,
        if (_search.isNotEmpty) 'search': _search,
        if (_typeFilter != null) 'type': _typeFilter,
      });
      final meta = res['meta'] as Map<String, dynamic>? ?? {};
      if (!mounted) return;
      setState(() {
        _universities = (res['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        _page = asInt(meta['current_page'], 1);
        _lastPage = asInt(meta['last_page'], 1);
        _total = asInt(meta['total'], _universities.length);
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

  Future<void> _openUniversityForm({Map<String, dynamic>? existing}) async {
    final nameCtrl = TextEditingController(text: existing?['name']?.toString() ?? '');
    final shortCtrl = TextEditingController(text: existing?['short_name']?.toString() ?? '');
    final cityCtrl = TextEditingController(text: existing?['location_city']?.toString() ?? '');
    final provCtrl = TextEditingController(text: existing?['location_province']?.toString() ?? '');
    final descCtrl = TextEditingController(text: existing?['description']?.toString() ?? '');
    final webCtrl = TextEditingController(text: existing?['official_website']?.toString() ?? '');
    final emailCtrl = TextEditingController(text: existing?['contact_email']?.toString() ?? '');
    String type = existing?['type']?.toString() ?? 'PTN';

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(existing == null ? 'Tambah Universitas' : 'Edit Universitas'),
          content: SizedBox(
            width: 540,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama Universitas *')),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: TextField(controller: shortCtrl, decoration: const InputDecoration(labelText: 'Singkatan (UI/ITB/dll)'))),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: type,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Jenis PT *'),
                          items: const [
                            DropdownMenuItem(value: 'PTN', child: Text('PTN')),
                            DropdownMenuItem(value: 'PTS', child: Text('PTS')),
                            DropdownMenuItem(value: 'PTK', child: Text('PTK')),
                            DropdownMenuItem(value: 'Politeknik', child: Text('Politeknik')),
                          ],
                          onChanged: (v) => setModalState(() => type = v ?? 'PTN'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: TextField(controller: cityCtrl, decoration: const InputDecoration(labelText: 'Kota / Kabupaten *'))),
                      const SizedBox(width: 12),
                      Expanded(child: TextField(controller: provCtrl, decoration: const InputDecoration(labelText: 'Provinsi *'))),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: webCtrl, decoration: const InputDecoration(labelText: 'Website Resmi (https://...)')),
                  const SizedBox(height: 12),
                  TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Email Kontak Resmi')),
                  const SizedBox(height: 12),
                  TextField(controller: descCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Deskripsi *')),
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
                    'short_name': shortCtrl.text.trim().isEmpty ? null : shortCtrl.text.trim(),
                    'type': type,
                    'location_city': cityCtrl.text.trim(),
                    'location_province': provCtrl.text.trim(),
                    'official_website': webCtrl.text.trim().isEmpty ? null : webCtrl.text.trim(),
                    'contact_email': emailCtrl.text.trim().isEmpty ? null : emailCtrl.text.trim(),
                    'description': descCtrl.text.trim(),
                  };
                  if (existing == null) {
                    await api.post('/admin/universities', data: payload);
                  } else {
                    await api.put('/admin/universities/${existing['id']}', data: payload);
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
      if (mounted) showAppSnack(context, 'Data universitas berhasil disimpan.');
      _load();
    }
  }

  Future<void> _openAddProgramDialog(Map<String, dynamic> university) async {
    final nameCtrl = TextEditingController();
    final facultyCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String degree = 'S1';
    int? majorId;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text('Tambah Program Studi — ${university['name']}'),
          content: SizedBox(
            width: 480,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama Program Studi *')),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: degree,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Jenjang'),
                        items: const [
                          DropdownMenuItem(value: 'S1', child: Text('S1')),
                          DropdownMenuItem(value: 'D4', child: Text('D4')),
                          DropdownMenuItem(value: 'D3', child: Text('D3')),
                          DropdownMenuItem(value: 'S2', child: Text('S2')),
                          DropdownMenuItem(value: 'S3', child: Text('S3')),
                          DropdownMenuItem(value: 'Profesi', child: Text('Profesi')),
                        ],
                        onChanged: (v) => setModalState(() => degree = v ?? 'S1'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<int?>(
                        initialValue: majorId,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Hubungkan Jurusan'),
                        items: [
                          const DropdownMenuItem(value: null, child: Text('— Opsional —')),
                          ..._majors.map((m) => DropdownMenuItem(value: asInt(m['id']), child: Text(m['name']?.toString() ?? '', overflow: TextOverflow.ellipsis))),
                        ],
                        onChanged: (v) => setModalState(() => majorId = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(controller: facultyCtrl, decoration: const InputDecoration(labelText: 'Fakultas')),
                const SizedBox(height: 12),
                TextField(controller: descCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Deskripsi Program Studi')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () async {
                try {
                  await ref.read(apiClientProvider).post('/admin/universities/${university['id']}/programs', data: {
                    'name': nameCtrl.text.trim(),
                    'degree_level': degree,
                    'major_id': majorId,
                    'faculty': facultyCtrl.text.trim().isEmpty ? null : facultyCtrl.text.trim(),
                    'description': descCtrl.text.trim().isEmpty ? null : descCtrl.text.trim(),
                  });
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (e) {
                  if (mounted) showAppSnack(context, e.toString(), isError: true);
                }
              },
              child: const Text('Tambah Prodi'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      if (mounted) showAppSnack(context, 'Program studi ditambahkan.');
      _load();
    }
  }

  Future<void> _archiveUniversity(int id) async {
    try {
      await ref.read(apiClientProvider).delete('/admin/universities/$id');
      if (mounted) showAppSnack(context, 'Universitas diarsipkan.');
      _load();
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _archiveProgram(int programId) async {
    try {
      await ref.read(apiClientProvider).delete('/admin/study-programs/$programId');
      if (mounted) showAppSnack(context, 'Program studi diarsipkan.');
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
            title: 'Manajemen Universitas & Program Studi',
            subtitle: 'Total $_total perguruan tinggi • Kelola kampus, tautan resmi, dan pemetaan program studi ke katalog jurusan',
            action: ElevatedButton.icon(
              onPressed: () => _openUniversityForm(),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Tambah Universitas'),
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
                  decoration: const InputDecoration(hintText: 'Cari universitas atau kota...', prefixIcon: Icon(Icons.search_rounded, size: 20)),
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
                width: 185,
                child: DropdownButtonFormField<String?>(
                  initialValue: _typeFilter,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Jenis PT'),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('Semua Jenis', overflow: TextOverflow.ellipsis)),
                    DropdownMenuItem(value: 'PTN', child: Text('PTN', overflow: TextOverflow.ellipsis)),
                    DropdownMenuItem(value: 'PTS', child: Text('PTS', overflow: TextOverflow.ellipsis)),
                    DropdownMenuItem(value: 'Politeknik', child: Text('Politeknik', overflow: TextOverflow.ellipsis)),
                    DropdownMenuItem(value: 'PTK', child: Text('PTK', overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (v) {
                    setState(() {
                      _typeFilter = v;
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
            const LoadingView(message: 'Memuat data universitas...')
          else if (_error != null)
            ErrorStateView(message: _error!, onRetry: _load)
          else ...[
            ..._universities.map((u) {
              final programs = (u['study_programs'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
              final totalProdi = asInt(u['study_programs_count']);
              return Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(18),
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
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(u['name']?.toString() ?? '', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                                StatusBadge.info(u['type']?.toString() ?? ''),
                                StatusBadge.neutral('$totalProdi Prodi'),
                              ],
                            ),
                            Text(
                              '${u['location_city']}, ${u['location_province']} • ${u['official_website'] ?? '-'}',
                              style: const TextStyle(fontSize: 12, color: MajorFitColors.textMuted),
                            ),
                          ],
                        ),
                        Wrap(
                          spacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => _openAddProgramDialog(u),
                              icon: const Icon(Icons.add_rounded, size: 16),
                              label: const Text('Tambah Prodi'),
                            ),
                            IconButton(icon: const Icon(Icons.edit_outlined, size: 18), onPressed: () => _openUniversityForm(existing: u)),
                            IconButton(icon: const Icon(Icons.archive_outlined, size: 18, color: MajorFitColors.error), onPressed: () => _archiveUniversity(asInt(u['id']))),
                          ],
                        ),
                      ],
                    ),
                    if (programs.isNotEmpty) ...[
                      const Divider(height: 20),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ...programs.map((sp) {
                            return Chip(
                              label: Text('${sp['degree_level']} ${sp['name']}', style: const TextStyle(fontSize: 12)),
                              deleteIcon: const Icon(Icons.close, size: 15),
                              onDeleted: () => _archiveProgram(asInt(sp['id'])),
                            );
                          }),
                          if (totalProdi > programs.length)
                            Chip(
                              label: Text('+${totalProdi - programs.length} prodi lainnya', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              );
            }),
            if (_lastPage > 1)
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
                    Text('Halaman $_page dari $_lastPage (Total $_total PT)', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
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
      ),
    );
  }
}
