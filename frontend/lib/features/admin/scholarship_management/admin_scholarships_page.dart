import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';

class AdminScholarshipsPage extends ConsumerStatefulWidget {
  const AdminScholarshipsPage({super.key});

  @override
  ConsumerState<AdminScholarshipsPage> createState() => _AdminScholarshipsPageState();
}

class _AdminScholarshipsPageState extends ConsumerState<AdminScholarshipsPage> {
  List<Map<String, dynamic>> _items = [];
  String _search = '';
  String? _status;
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
      final res = await ref.read(apiClientProvider).get('/admin/scholarships', queryParameters: {
        'per_page': 50,
        if (_search.isNotEmpty) 'search': _search,
        if (_status != null) 'status': _status,
      });
      if (!mounted) return;
      setState(() {
        _items = (res['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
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
    final providerCtrl = TextEditingController(text: existing?['provider']?.toString() ?? '');
    final catCtrl = TextEditingController(text: existing?['category']?.toString() ?? 'Pemerintah');
    final levelCtrl = TextEditingController(text: existing?['education_level']?.toString() ?? 'S1');
    final descCtrl = TextEditingController(text: existing?['description']?.toString() ?? '');
    final reqCtrl = TextEditingController(text: ((existing?['requirements'] as List?) ?? []).map((e) => e.toString()).join('; '));
    final benCtrl = TextEditingController(text: ((existing?['benefits'] as List?) ?? []).map((e) => e.toString()).join('; '));
    final startCtrl = TextEditingController(text: existing?['registration_start']?.toString() ?? '');
    final deadlineCtrl = TextEditingController(text: existing?['deadline']?.toString() ?? '');
    final webCtrl = TextEditingController(text: existing?['official_website']?.toString() ?? '');
    String status = existing?['status']?.toString() ?? 'open';

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(existing == null ? 'Tambah Beasiswa' : 'Edit Beasiswa'),
          content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama Beasiswa *')),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: TextField(controller: providerCtrl, decoration: const InputDecoration(labelText: 'Penyelenggara *'))),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: status,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Status *'),
                          items: const [
                            DropdownMenuItem(value: 'open', child: Text('Dibuka (open)')),
                            DropdownMenuItem(value: 'upcoming', child: Text('Segera (upcoming)')),
                            DropdownMenuItem(value: 'closed', child: Text('Ditutup (closed)')),
                            DropdownMenuItem(value: 'archived', child: Text('Diarsipkan')),
                          ],
                          onChanged: (v) => setModalState(() => status = v ?? 'open'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: TextField(controller: catCtrl, decoration: const InputDecoration(labelText: 'Kategori *'))),
                      const SizedBox(width: 12),
                      Expanded(child: TextField(controller: levelCtrl, decoration: const InputDecoration(labelText: 'Jenjang Pendidikan *'))),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: TextField(controller: startCtrl, decoration: const InputDecoration(labelText: 'Mulai (YYYY-MM-DD)'))),
                      const SizedBox(width: 12),
                      Expanded(child: TextField(controller: deadlineCtrl, decoration: const InputDecoration(labelText: 'Deadline (YYYY-MM-DD)'))),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: webCtrl, decoration: const InputDecoration(labelText: 'Tautan Website Resmi (https://...)')),
                  const SizedBox(height: 12),
                  TextField(controller: descCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Deskripsi *')),
                  const SizedBox(height: 12),
                  TextField(controller: reqCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Persyaratan (pisahkan dengan titik koma ;)')),
                  const SizedBox(height: 12),
                  TextField(controller: benCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Manfaat (pisahkan dengan titik koma ;)')),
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
                    'provider': providerCtrl.text.trim(),
                    'category': catCtrl.text.trim(),
                    'education_level': levelCtrl.text.trim(),
                    'description': descCtrl.text.trim(),
                    'status': status,
                    'registration_start': startCtrl.text.trim().isEmpty ? null : startCtrl.text.trim(),
                    'deadline': deadlineCtrl.text.trim().isEmpty ? null : deadlineCtrl.text.trim(),
                    'official_website': webCtrl.text.trim().isEmpty ? null : webCtrl.text.trim(),
                    'requirements': reqCtrl.text.split(';').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
                    'benefits': benCtrl.text.split(';').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
                  };
                  if (existing == null) {
                    await api.post('/admin/scholarships', data: payload);
                  } else {
                    await api.put('/admin/scholarships/${existing['id']}', data: payload);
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
      if (mounted) showAppSnack(context, 'Data beasiswa disimpan.');
      _load();
    }
  }

  Future<void> _archive(int id) async {
    try {
      await ref.read(apiClientProvider).delete('/admin/scholarships/$id');
      if (mounted) showAppSnack(context, 'Beasiswa diarsipkan.');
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
            title: 'Manajemen Beasiswa',
            subtitle: 'Kelola daftar beasiswa resmi, persyaratan, deadline pendaftaran, status aktif, dan tanggal verifikasi',
            action: ElevatedButton.icon(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Tambah Beasiswa'),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(
                width: 280,
                child: TextField(
                  decoration: const InputDecoration(hintText: 'Cari nama atau penyelenggara...', prefixIcon: Icon(Icons.search_rounded, size: 20)),
                  onChanged: (v) {
                    _search = v;
                    _load();
                  },
                ),
              ),
              SizedBox(
                width: 200,
                child: DropdownButtonFormField<String?>(
                  initialValue: _status,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('Semua Status')),
                    DropdownMenuItem(value: 'open', child: Text('Dibuka')),
                    DropdownMenuItem(value: 'upcoming', child: Text('Segera Dibuka')),
                    DropdownMenuItem(value: 'closed', child: Text('Ditutup')),
                  ],
                  onChanged: (v) {
                    setState(() => _status = v);
                    _load();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_loading)
            const LoadingView(message: 'Memuat data beasiswa...')
          else if (_error != null)
            ErrorStateView(message: _error!, onRetry: _load)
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
                    DataColumn(label: Text('Beasiswa & Penyelenggara')),
                    DataColumn(label: Text('Kategori / Jenjang')),
                    DataColumn(label: Text('Deadline')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Aksi')),
                  ],
                  rows: _items.map((s) {
                    final st = s['status']?.toString() ?? '';
                    return DataRow(cells: [
                      DataCell(Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s['name']?.toString() ?? '-', style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text(s['provider']?.toString() ?? '', style: const TextStyle(fontSize: 12, color: MajorFitColors.textMuted)),
                        ],
                      )),
                      DataCell(Text('${s['category']} • ${s['education_level']}', style: const TextStyle(fontSize: 12.5))),
                      DataCell(Text(s['deadline']?.toString() ?? '-')),
                      DataCell(
                        st == 'open'
                            ? StatusBadge.success('Dibuka')
                            : (st == 'upcoming' ? StatusBadge.warning('Segera') : StatusBadge.neutral(st)),
                      ),
                      DataCell(Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(icon: const Icon(Icons.edit_outlined, size: 18), onPressed: () => _openForm(existing: s)),
                          IconButton(icon: const Icon(Icons.archive_outlined, size: 18, color: MajorFitColors.error), onPressed: () => _archive(asInt(s['id']))),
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
