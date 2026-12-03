import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';

class AdminQuestionsPage extends ConsumerStatefulWidget {
  const AdminQuestionsPage({super.key});

  @override
  ConsumerState<AdminQuestionsPage> createState() => _AdminQuestionsPageState();
}

class _AdminQuestionsPageState extends ConsumerState<AdminQuestionsPage> {
  List<Map<String, dynamic>> _assessments = [];
  List<Map<String, dynamic>> _questions = [];
  int? _selectedAssessmentId;
  String? _filterType;
  String _search = '';
  int _page = 1;
  int _lastPage = 1;
  int _total = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final aRes = await ref.read(apiClientProvider).get('/admin/assessments');
      _assessments = (aRes['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    } catch (_) {}
    await _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get('/admin/questions', queryParameters: {
        'page': _page,
        'per_page': 15,
        if (_filterType != null) 'type': _filterType,
        if (_selectedAssessmentId != null) 'assessment_id': _selectedAssessmentId,
        if (_search.isNotEmpty) 'search': _search,
      });
      final meta = res['meta'] as Map<String, dynamic>? ?? {};
      if (!mounted) return;
      setState(() {
        _questions = (res['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        _lastPage = asInt(meta['last_page'], 1);
        _total = asInt(meta['total'], _questions.length);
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

  Future<void> _openQuestionDialog({Map<String, dynamic>? existing}) async {
    if (_assessments.isEmpty) {
      showAppSnack(context, 'Buat instrumen tes terlebih dahulu.', isError: true);
      return;
    }

    int assessmentId = existing != null
        ? asInt(existing['assessment_id'])
        : (_selectedAssessmentId ?? asInt(_assessments.first['id']));

    Map<String, dynamic> getAssessment(int id) =>
        _assessments.firstWhere((a) => asInt(a['id']) == id, orElse: () => _assessments.first);

    var currentAssessment = getAssessment(assessmentId);
    var domains = (currentAssessment['domains'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    int? domainId = existing != null
        ? asInt(existing['domain_id'])
        : (domains.isNotEmpty ? asInt(domains.first['id']) : null);

    final textCtrl = TextEditingController(text: existing?['question_text']?.toString() ?? '');
    final weightCtrl = TextEditingController(text: (existing?['weight'] ?? 1.0).toString());
    final orderCtrl = TextEditingController(text: (existing?['sort_order'] ?? (_total + 1)).toString());
    bool isReversed = existing?['is_reversed'] == true;
    bool isActive = existing?['is_active'] ?? true;

    final existingOpts = (existing?['options'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final optCtrls = List.generate(
      4,
      (i) => TextEditingController(text: i < existingOpts.length ? existingOpts[i]['option_text']?.toString() ?? '' : ''),
    );
    int correctIdx = existingOpts.indexWhere((o) => o['is_correct'] == true);
    if (correctIdx < 0) correctIdx = 0;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final isAcademic = currentAssessment['type'] == 'academic';
          return AlertDialog(
            title: Text(existing == null ? 'Tambah Pertanyaan Baru' : 'Edit Pertanyaan #${existing['id']}'),
            content: SizedBox(
              width: 560,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (existing == null) ...[
                      DropdownButtonFormField<int>(
                        initialValue: assessmentId,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Instrumen Tes *'),
                        items: _assessments
                            .map((a) => DropdownMenuItem(
                                  value: asInt(a['id']),
                                  child: Text('${a['title']} (${a['type'].toString().toUpperCase()} v${a['version']})', overflow: TextOverflow.ellipsis),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v == null) return;
                          setModalState(() {
                            assessmentId = v;
                            currentAssessment = getAssessment(v);
                            domains = (currentAssessment['domains'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
                            domainId = domains.isNotEmpty ? asInt(domains.first['id']) : null;
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                    ],
                    DropdownButtonFormField<int?>(
                      initialValue: domainId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Domain / Dimensi *'),
                      items: domains
                          .map((d) => DropdownMenuItem(value: asInt(d['id']), child: Text('${d['code']} — ${d['name']}', overflow: TextOverflow.ellipsis)))
                          .toList(),
                      onChanged: (v) => setModalState(() => domainId = v),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: textCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(labelText: 'Teks Pertanyaan / Pernyataan *'),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: weightCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Bobot Penilaian'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: orderCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Urutan Tampil'),
                          ),
                        ),
                      ],
                    ),
                    if (!isAcademic)
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Reverse Scoring (Skala Terbalik 6 - nilai)'),
                        value: isReversed,
                        onChanged: (v) => setModalState(() => isReversed = v),
                      ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Pertanyaan Aktif'),
                      value: isActive,
                      onChanged: (v) => setModalState(() => isActive = v),
                    ),
                    if (isAcademic) ...[
                      const Divider(height: 20),
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text('Pilihan Jawaban (Pilih Radio untuk Kunci Benar)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      ),
                      const SizedBox(height: 8),
                      RadioGroup<int>(
                        groupValue: correctIdx,
                        onChanged: (v) => setModalState(() => correctIdx = v ?? 0),
                        child: Column(
                          children: [
                            for (int i = 0; i < 4; i++)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  children: [
                                    Radio<int>(value: i),
                                    Expanded(
                                      child: TextField(
                                        controller: optCtrls[i],
                                        decoration: InputDecoration(labelText: 'Opsi ${['A', 'B', 'C', 'D'][i]}'),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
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
                    final payload = <String, dynamic>{
                      'assessment_id': assessmentId,
                      'domain_id': domainId,
                      'question_text': textCtrl.text.trim(),
                      'is_reversed': isReversed,
                      'weight': double.tryParse(weightCtrl.text.trim()) ?? 1.0,
                      'sort_order': int.tryParse(orderCtrl.text.trim()) ?? 1,
                      'is_active': isActive,
                    };
                    if (isAcademic) {
                      final labels = ['A', 'B', 'C', 'D'];
                      payload['options'] = List.generate(4, (i) => {
                            'option_label': labels[i],
                            'option_text': optCtrls[i].text.trim(),
                            'is_correct': i == correctIdx,
                            'score_value': i == correctIdx ? 1 : 0,
                          });
                    }
                    if (existing == null) {
                      await api.post('/admin/questions', data: payload);
                    } else {
                      await api.put('/admin/questions/${existing['id']}', data: payload);
                    }
                    if (ctx.mounted) Navigator.pop(ctx, true);
                  } catch (e) {
                    if (mounted) showAppSnack(context, e.toString(), isError: true);
                  }
                },
                child: const Text('Simpan Pertanyaan'),
              ),
            ],
          );
        },
      ),
    );

    if (saved == true) {
      if (mounted) showAppSnack(context, 'Pertanyaan berhasil disimpan.');
      _loadQuestions();
    }
  }

  Future<void> _archiveQuestion(int id) async {
    try {
      await ref.read(apiClientProvider).delete('/admin/questions/$id');
      if (mounted) showAppSnack(context, 'Pertanyaan diarsipkan.');
      _loadQuestions();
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
            title: 'Manajemen Pertanyaan (Bank Soal)',
            subtitle: 'Total $_total pertanyaan • Kelola domain, bobot, urutan, reverse scoring RIASEC, dan kunci jawaban akademik',
            action: ElevatedButton.icon(
              onPressed: () => _openQuestionDialog(),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Tambah Pertanyaan'),
            ),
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
                  width: 260,
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Cari teks pertanyaan...',
                      prefixIcon: Icon(Icons.search_rounded, size: 20),
                    ),
                    onChanged: (v) {
                      _search = v;
                      _page = 1;
                      _loadQuestions();
                    },
                  ),
                ),
                SizedBox(
                  width: 185,
                  child: DropdownButtonFormField<String?>(
                    initialValue: _filterType,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Jenis Tes'),
                    items: const [
                      DropdownMenuItem(value: null, child: Text('Semua Jenis')),
                      DropdownMenuItem(value: 'riasec', child: Text('RIASEC')),
                      DropdownMenuItem(value: 'academic', child: Text('Akademik')),
                    ],
                    onChanged: (v) {
                      setState(() {
                        _filterType = v;
                        _page = 1;
                      });
                      _loadQuestions();
                    },
                  ),
                ),
                SizedBox(
                  width: 290,
                  child: DropdownButtonFormField<int?>(
                    initialValue: _selectedAssessmentId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Instrumen Tes'),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Semua Instrumen')),
                      ..._assessments.map((a) => DropdownMenuItem(
                            value: asInt(a['id']),
                            child: Text('${a['title']} (v${a['version']})', overflow: TextOverflow.ellipsis),
                          )),
                    ],
                    onChanged: (v) {
                      setState(() {
                        _selectedAssessmentId = v;
                        _page = 1;
                      });
                      _loadQuestions();
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_loading)
            const LoadingView(message: 'Memuat bank pertanyaan...')
          else if (_error != null)
            ErrorStateView(message: _error!, onRetry: _loadQuestions)
          else if (_questions.isEmpty)
            const EmptyStateView(icon: Icons.list_alt_outlined, title: 'Tidak Ada Pertanyaan', description: 'Tambahkan pertanyaan baru atau ubah filter.')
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
                        DataColumn(label: Text('#')),
                        DataColumn(label: Text('Tes & Domain')),
                        DataColumn(label: Text('Teks Pertanyaan')),
                        DataColumn(label: Text('Kunci / Sifat')),
                        DataColumn(label: Text('Bobot')),
                        DataColumn(label: Text('Aksi')),
                      ],
                      rows: _questions.map((q) {
                        final assess = q['assessment'] as Map<String, dynamic>? ?? {};
                        final dom = q['domain'] as Map<String, dynamic>? ?? {};
                        final opts = (q['options'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
                        final correctOpt = opts.where((o) => o['is_correct'] == true).firstOrNull;
                        final isAcad = assess['type'] == 'academic';

                        return DataRow(cells: [
                          DataCell(Text('${q['sort_order']}')),
                          DataCell(Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${assess['type'].toString().toUpperCase()} v${assess['version']}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                              StatusBadge.info('${dom['code']} • ${dom['name']}'),
                            ],
                          )),
                          DataCell(SizedBox(
                            width: 380,
                            child: Text(q['question_text']?.toString() ?? '', maxLines: 2, overflow: TextOverflow.ellipsis),
                          )),
                          DataCell(
                            isAcad
                                ? StatusBadge.success('Kunci: ${correctOpt?['option_label'] ?? '-'}')
                                : (q['is_reversed'] == true ? StatusBadge.warning('Reversed') : StatusBadge.neutral('Normal')),
                          ),
                          DataCell(Text('${q['weight']}')),
                          DataCell(Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(icon: const Icon(Icons.edit_outlined, size: 18), onPressed: () => _openQuestionDialog(existing: q)),
                              IconButton(icon: const Icon(Icons.archive_outlined, size: 18, color: MajorFitColors.error), onPressed: () => _archiveQuestion(asInt(q['id']))),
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
                          Text('Halaman $_page dari $_lastPage', style: const TextStyle(fontSize: 12.5)),
                          IconButton(
                            onPressed: _page > 1
                                ? () {
                                    setState(() => _page--);
                                    _loadQuestions();
                                  }
                                : null,
                            icon: const Icon(Icons.chevron_left_rounded),
                          ),
                          IconButton(
                            onPressed: _page < _lastPage
                                ? () {
                                    setState(() => _page++);
                                    _loadQuestions();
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
