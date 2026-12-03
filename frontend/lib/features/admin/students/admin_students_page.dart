import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';

class AdminStudentsPage extends ConsumerStatefulWidget {
  const AdminStudentsPage({super.key});

  @override
  ConsumerState<AdminStudentsPage> createState() => _AdminStudentsPageState();
}

class _AdminStudentsPageState extends ConsumerState<AdminStudentsPage> {
  List<Map<String, dynamic>> _students = [];
  int _page = 1;
  int _lastPage = 1;
  int _total = 0;
  String _search = '';
  String? _level;
  String? _grade;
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
      final res = await ref.read(apiClientProvider).get('/admin/students', queryParameters: {
        'page': _page,
        'per_page': 12,
        if (_search.isNotEmpty) 'search': _search,
        if (_level != null) 'education_level': _level,
        if (_grade != null) 'grade_level': _grade,
        if (_status != null) 'status': _status,
      });
      final meta = res['meta'] as Map<String, dynamic>? ?? {};
      if (!mounted) return;
      setState(() {
        _students = (res['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        _lastPage = asInt(meta['last_page'], 1);
        _total = asInt(meta['total'], _students.length);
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

  Future<void> _toggleStatus(Map<String, dynamic> s) async {
    final id = asInt(s['id']);
    final current = s['status']?.toString() ?? 'active';
    final next = current == 'active' ? 'suspended' : 'active';

    try {
      await ref.read(apiClientProvider).patch('/admin/students/$id/status', data: {'status': next});
      if (mounted) showAppSnack(context, 'Status siswa diubah menjadi $next.');
      _load();
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _openDetail(int studentId) async {
    try {
      final res = await ref.read(apiClientProvider).get('/admin/students/$studentId');
      final data = res['data'] as Map<String, dynamic>;
      final student = data['student'] as Map<String, dynamic>;
      final sp = student['student_profile'] as Map<String, dynamic>? ?? {};
      final results = (data['assessment_results'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
      final recs = (data['recommendation_runs'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];

      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 740, maxHeight: 660),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
                  decoration: const BoxDecoration(
                    color: MajorFitColors.navyDark,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(student['name']?.toString() ?? '', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                            Text('${student['email']} • ${sp['education_level'] ?? '-'} Kelas ${sp['grade_level'] ?? '-'} • ${sp['school_name'] ?? '-'}', style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
                          ],
                        ),
                      ),
                      IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close, color: Colors.white)),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            student['status'] == 'active' ? StatusBadge.success('Akun Aktif') : StatusBadge.error('Dinonaktifkan'),
                            if (sp['major_track'] != null) StatusBadge.info('Peminatan: ${sp['major_track']}'),
                            if (sp['city'] != null) StatusBadge.neutral('${sp['city']}, ${sp['province'] ?? ''}'),
                            StatusBadge.neutral('Career Plans: ${asInt(data['career_plans_count'])}'),
                          ],
                        ),
                        const Divider(height: 28),
                        Text('Riwayat Hasil Tes (${results.length})', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                        const SizedBox(height: 8),
                        if (results.isEmpty)
                          const Text('Siswa ini belum menyelesaikan tes apa pun.', style: TextStyle(color: MajorFitColors.textMuted))
                        else
                          ...results.map((r) => ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: Text('${r['assessment']?['title'] ?? r['assessment_type']} (v${r['assessment_version']})', style: const TextStyle(fontWeight: FontWeight.w600)),
                                subtitle: Text(formatIsoDate(r['calculated_at']?.toString(), withTime: true)),
                                trailing: StatusBadge.info(
                                  r['assessment_type'] == 'riasec'
                                      ? 'Kode ${r['riasec_code']}'
                                      : 'Skor ${asDouble(r['overall_score']).toStringAsFixed(1)}',
                                ),
                              )),
                        const Divider(height: 28),
                        Text('Ringkasan Rekomendasi (${recs.length} run)', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                        const SizedBox(height: 8),
                        if (recs.isEmpty)
                          const Text('Belum ada rekomendasi yang dihasilkan.', style: TextStyle(color: MajorFitColors.textMuted))
                        else
                          ...recs.map((run) {
                            final items = (run['items'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(color: MajorFitColors.background, borderRadius: BorderRadius.circular(10), border: Border.all(color: MajorFitColors.border)),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Run #${run['id']} • Algoritma v${run['algorithm_version']} (${asDouble(run['interest_weight']).toStringAsFixed(0)}/${asDouble(run['academic_weight']).toStringAsFixed(0)}) • ${formatIsoDate(run['generated_at']?.toString(), withTime: true)}',
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: items.take(3).map((it) => StatusBadge.success('#${it['rank']} ${it['major']?['name'] ?? '-'} (${asDouble(it['final_score']).toStringAsFixed(1)}%)')).toList(),
                                  ),
                                ],
                              ),
                            );
                          }),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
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
            title: 'Manajemen Siswa',
            subtitle: 'Total $_total siswa terdaftar • Cari, filter berdasarkan jenjang/kelas, tinjau riwayat tes, dan kelola status akun',
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: MajorFitColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: MajorFitColors.border),
            ),
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: 280,
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Cari nama, email, atau sekolah...',
                      prefixIcon: Icon(Icons.search_rounded, size: 20),
                    ),
                    onChanged: (v) {
                      _search = v;
                      _page = 1;
                      _load();
                    },
                  ),
                ),
                SizedBox(
                  width: 155,
                  child: DropdownButtonFormField<String?>(
                    initialValue: _level,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Jenjang'),
                    items: const [
                      DropdownMenuItem(value: null, child: Text('Semua')),
                      DropdownMenuItem(value: 'SMA', child: Text('SMA')),
                      DropdownMenuItem(value: 'SMK', child: Text('SMK')),
                    ],
                    onChanged: (v) {
                      setState(() {
                        _level = v;
                        _page = 1;
                      });
                      _load();
                    },
                  ),
                ),
                SizedBox(
                  width: 155,
                  child: DropdownButtonFormField<String?>(
                    initialValue: _grade,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Kelas'),
                    items: const [
                      DropdownMenuItem(value: null, child: Text('Semua')),
                      DropdownMenuItem(value: '10', child: Text('Kelas 10')),
                      DropdownMenuItem(value: '11', child: Text('Kelas 11')),
                      DropdownMenuItem(value: '12', child: Text('Kelas 12')),
                    ],
                    onChanged: (v) {
                      setState(() {
                        _grade = v;
                        _page = 1;
                      });
                      _load();
                    },
                  ),
                ),
                SizedBox(
                  width: 185,
                  child: DropdownButtonFormField<String?>(
                    initialValue: _status,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Status Akun'),
                    items: const [
                      DropdownMenuItem(value: null, child: Text('Semua')),
                      DropdownMenuItem(value: 'active', child: Text('Aktif')),
                      DropdownMenuItem(value: 'suspended', child: Text('Dinonaktifkan')),
                    ],
                    onChanged: (v) {
                      setState(() {
                        _status = v;
                        _page = 1;
                      });
                      _load();
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_loading)
            const LoadingView(message: 'Memuat data siswa...')
          else if (_error != null)
            ErrorStateView(message: _error!, onRetry: _load)
          else if (_students.isEmpty)
            const EmptyStateView(icon: Icons.groups_outlined, title: 'Siswa Tidak Ditemukan', description: 'Tidak ada data siswa yang cocok dengan filter.')
          else
            Container(
              decoration: BoxDecoration(
                color: MajorFitColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: MajorFitColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('Nama & Email')),
                        DataColumn(label: Text('Jenjang / Kelas')),
                        DataColumn(label: Text('Sekolah')),
                        DataColumn(label: Text('Tes Selesai')),
                        DataColumn(label: Text('Status')),
                        DataColumn(label: Text('Aksi')),
                      ],
                      rows: _students.map((s) {
                        final sp = s['student_profile'] as Map<String, dynamic>? ?? {};
                        final active = s['status'] == 'active';
                        return DataRow(cells: [
                          DataCell(Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(s['name']?.toString() ?? '-', style: const TextStyle(fontWeight: FontWeight.w700)),
                              Text(s['email']?.toString() ?? '', style: const TextStyle(fontSize: 12, color: MajorFitColors.textMuted)),
                            ],
                          )),
                          DataCell(Text('${sp['education_level'] ?? '-'} • Kelas ${sp['grade_level'] ?? '-'}')),
                          DataCell(Text(sp['school_name']?.toString() ?? '-')),
                          DataCell(Text('RIASEC: ${asInt(s['riasec_count'])} | Akad: ${asInt(s['academic_count'])} | Rek: ${asInt(s['recommendation_count'])}', style: const TextStyle(fontSize: 12.5))),
                          DataCell(active ? StatusBadge.success('Aktif') : StatusBadge.error('Nonaktif')),
                          DataCell(Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextButton(onPressed: () => _openDetail(asInt(s['id'])), child: const Text('Detail')),
                              TextButton(
                                onPressed: () => _toggleStatus(s),
                                style: TextButton.styleFrom(foregroundColor: active ? MajorFitColors.error : MajorFitColors.success),
                                child: Text(active ? 'Nonaktifkan' : 'Aktifkan'),
                              ),
                            ],
                          )),
                        ]);
                      }).toList(),
                    ),
                  ),
                  if (_lastPage > 1)
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text('Halaman $_page dari $_lastPage', style: const TextStyle(fontSize: 12.5, color: MajorFitColors.textMuted)),
                          const SizedBox(width: 12),
                          IconButton(
                            onPressed: _page > 1
                                ? () {
                                    setState(() => _page--);
                                    _load();
                                  }
                                : null,
                            icon: const Icon(Icons.chevron_left_rounded),
                          ),
                          IconButton(
                            onPressed: _page < _lastPage
                                ? () {
                                    setState(() => _page++);
                                    _load();
                                  }
                                : null,
                            icon: const Icon(Icons.chevron_right_rounded),
                          ),
                        ],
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
