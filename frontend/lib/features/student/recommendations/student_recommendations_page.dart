import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';

class StudentRecommendationsPage extends ConsumerStatefulWidget {
  const StudentRecommendationsPage({super.key});

  @override
  ConsumerState<StudentRecommendationsPage> createState() => _StudentRecommendationsPageState();
}

class _StudentRecommendationsPageState extends ConsumerState<StudentRecommendationsPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  // Recommendations tab state
  Map<String, dynamic>? _readiness;
  String _disclaimer = '';
  Map<String, dynamic>? _activeRun;
  List<Map<String, dynamic>> _historyRuns = [];
  bool _loadingRec = true;
  bool _generating = false;
  String? _recError;

  // Majors catalog tab state
  List<Map<String, dynamic>> _majors = [];
  List<String> _categories = [];
  List<String> _fields = [];
  String _search = '';
  String? _selectedCategory;
  String? _selectedField;
  bool _loadingMajors = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadRecommendations();
    _loadMajors();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadRecommendations() async {
    setState(() {
      _loadingRec = true;
      _recError = null;
    });
    try {
      final api = ref.read(apiClientProvider);
      final latestRes = await api.get('/recommendations/latest');
      final histRes = await api.get('/recommendations/history');
      final data = latestRes['data'] as Map<String, dynamic>? ?? {};

      if (!mounted) return;
      setState(() {
        _readiness = data['readiness'] as Map<String, dynamic>?;
        _disclaimer = data['disclaimer']?.toString() ?? '';
        _activeRun = data['recommendation'] as Map<String, dynamic>?;
        _historyRuns = (histRes['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        _loadingRec = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _recError = e.toString();
        _loadingRec = false;
      });
    }
  }

  Future<void> _generateRecommendation() async {
    setState(() => _generating = true);
    try {
      final res = await ref.read(apiClientProvider).post('/recommendations/generate');
      if (!mounted) return;
      setState(() {
        _activeRun = res['data'] as Map<String, dynamic>?;
      });
      showAppSnack(context, 'Rekomendasi jurusan MajorFit berhasil diperbarui!');
      _loadRecommendations();
    } catch (e) {
      if (!mounted) return;
      showAppSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  Future<void> _loadHistoryRun(int runId) async {
    setState(() => _loadingRec = true);
    try {
      final res = await ref.read(apiClientProvider).get('/recommendations/history/$runId');
      if (!mounted) return;
      setState(() {
        _activeRun = res['data'] as Map<String, dynamic>?;
        _loadingRec = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingRec = false);
      showAppSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _loadMajors() async {
    setState(() => _loadingMajors = true);
    try {
      final res = await ref.read(apiClientProvider).get('/majors', queryParameters: {
        'per_page': 50,
        if (_search.isNotEmpty) 'search': _search,
        if (_selectedCategory != null) 'category': _selectedCategory,
        if (_selectedField != null) 'field_of_study': _selectedField,
      });
      final filters = res['filters'] as Map<String, dynamic>? ?? {};
      if (!mounted) return;
      setState(() {
        _majors = (res['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        _categories = (filters['categories'] as List?)?.map((e) => e.toString()).toList() ?? [];
        _fields = (filters['fields_of_study'] as List?)?.map((e) => e.toString()).toList() ?? [];
        _loadingMajors = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingMajors = false);
    }
  }

  Future<void> _toggleFavoriteMajor(int majorId, bool currentlyFavorited) async {
    try {
      final api = ref.read(apiClientProvider);
      if (currentlyFavorited) {
        await api.delete('/favorites/majors/$majorId');
        if (mounted) showAppSnack(context, 'Jurusan dihapus dari favorit.');
      } else {
        await api.post('/favorites/majors', data: {'major_id': majorId});
        if (mounted) showAppSnack(context, 'Jurusan disimpan ke favorit.');
      }
      _loadRecommendations();
      _loadMajors();
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _openMajorDetail(int majorId) async {
    try {
      final res = await ref.read(apiClientProvider).get('/majors/$majorId');
      final detail = res['data'] as Map<String, dynamic>;
      if (!mounted) return;

      final courses = (detail['core_courses'] as List?)?.map((e) => e.toString()).toList() ?? [];
      final comps = (detail['required_competencies'] as List?)?.map((e) => e.toString()).toList() ?? [];
      final careers = (detail['careers'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
      final programs = (detail['study_programs'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
      final riasecProfile = detail['riasec_profile'] is Map ? Map<String, dynamic>.from(detail['riasec_profile'] as Map) : <String, dynamic>{};
      final acadProfile = detail['academic_profile'] is Map ? Map<String, dynamic>.from(detail['academic_profile'] as Map) : <String, dynamic>{};

      await showDialog<void>(
        context: context,
        builder: (ctx) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720, maxHeight: 680),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
                  decoration: const BoxDecoration(
                    color: MajorFitColors.navy,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              detail['name']?.toString() ?? '',
                              style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800),
                            ),
                            Text(
                              '${detail['degree_level'] ?? 'S1'} • ${detail['category'] ?? ''} • ${detail['field_of_study'] ?? ''}',
                              style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close, color: Colors.white),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(detail['description']?.toString() ?? '', style: const TextStyle(height: 1.55)),
                        if (detail['career_outlook'] != null) ...[
                          const SizedBox(height: 14),
                          const Text('Prospek Karier', style: TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          Text(detail['career_outlook'].toString(), style: const TextStyle(color: MajorFitColors.textSecondary)),
                        ],
                        if (courses.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          const Text('Mata Kuliah Inti', style: TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 8),
                          Wrap(spacing: 8, runSpacing: 8, children: courses.map((c) => Chip(label: Text(c))).toList()),
                        ],
                        if (comps.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          const Text('Kompetensi yang Dibutuhkan', style: TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 8),
                          Wrap(spacing: 8, runSpacing: 8, children: comps.map((c) => StatusBadge.info(c)).toList()),
                        ],
                        if (riasecProfile.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          const Text('Profil RIASEC Jurusan', style: TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            children: ['R', 'I', 'A', 'S', 'E', 'C'].map((k) {
                              return StatusBadge(
                                label: '$k: ${asDouble(riasecProfile[k]).toStringAsFixed(0)}',
                                color: MajorFitColors.riasecColors[k] ?? MajorFitColors.blue,
                              );
                            }).toList(),
                          ),
                        ],
                        if (acadProfile.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          const Text('Target Kemampuan Akademik', style: TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            children: ['NUM', 'VER', 'LOG', 'SPA'].map((k) {
                              return StatusBadge(
                                label: '$k: ${asDouble(acadProfile[k]).toStringAsFixed(0)}',
                                color: MajorFitColors.academicColors[k] ?? MajorFitColors.navy,
                              );
                            }).toList(),
                          ),
                        ],
                        if (careers.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          const Text('Profesi Terkait', style: TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: careers.map((c) => StatusBadge.success(c['title']?.toString() ?? '')).toList(),
                          ),
                        ],
                        if (programs.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          Text(
                            'Universitas Penyedia Program Studi (${detail['study_programs_total'] ?? programs.length} Prodi Terdaftar)',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          ...programs.map((sp) {
                            final u = sp['university'] as Map<String, dynamic>?;
                            return ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.account_balance_outlined, size: 18, color: MajorFitColors.navy),
                              title: Text('${sp['degree_level']} ${sp['name']}'),
                              subtitle: Text('${u?['name'] ?? '-'} • ${u?['location_city'] ?? ''} (${u?['type'] ?? ''})'),
                            );
                          }),
                        ],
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
    return Column(
      children: [
        Container(
          color: MajorFitColors.surface,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: TabBar(
            controller: _tabController,
            labelColor: MajorFitColors.navy,
            indicatorColor: MajorFitColors.blue,
            tabs: const [
              Tab(text: 'Rekomendasi Untukmu'),
              Tab(text: 'Eksplorasi Katalog Jurusan'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildRecommendationTab(),
              _buildCatalogTab(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRecommendationTab() {
    if (_loadingRec) return const LoadingView(message: 'Memuat rekomendasi jurusan...');
    if (_recError != null) return ErrorStateView(message: _recError!, onRetry: _loadRecommendations);

    final canGenerate = _readiness?['can_generate'] == true;
    final hasRiasec = _readiness?['has_riasec'] == true;
    final hasAcademic = _readiness?['has_academic'] == true;
    final items = (_activeRun?['items'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!canGenerate)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: MajorFitColors.surface,
                borderRadius: BorderRadius.circular(MajorFitTheme.radiusLg),
                border: Border.all(color: MajorFitColors.warning.withValues(alpha: 0.5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.info_outline_rounded, color: MajorFitColors.accentDark),
                      SizedBox(width: 10),
                      Text('Rekomendasi Gabungan Membutuhkan Kedua Tes', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Untuk menghasilkan Indeks Kecocokan MajorFit yang objektif, selesaikan terlebih dahulu Tes Minat RIASEC dan Tes Kemampuan Akademik.',
                    style: TextStyle(color: MajorFitColors.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      StatusBadge(
                        label: hasRiasec ? 'Tes RIASEC: Selesai' : 'Tes RIASEC: Belum Selesai',
                        color: hasRiasec ? const Color(0xFF047857) : MajorFitColors.accentDark,
                        icon: hasRiasec ? Icons.check_circle : Icons.pending_outlined,
                      ),
                      StatusBadge(
                        label: hasAcademic ? 'Tes Akademik: Selesai' : 'Tes Akademik: Belum Selesai',
                        color: hasAcademic ? const Color(0xFF047857) : MajorFitColors.accentDark,
                        icon: hasAcademic ? Icons.check_circle : Icons.pending_outlined,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      if (!hasRiasec)
                        ElevatedButton(
                          onPressed: () => context.go('/student/riasec-test'),
                          child: const Text('Mulai Tes Minat RIASEC'),
                        ),
                      if (!hasAcademic)
                        FilledButton(
                          onPressed: () => context.go('/student/academic-test'),
                          child: const Text('Mulai Tes Kemampuan Akademik'),
                        ),
                    ],
                  ),
                ],
              ),
            )
          else ...[
            // Top Controls & Disclaimer
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: MajorFitColors.surface,
                borderRadius: BorderRadius.circular(MajorFitTheme.radiusMd),
                border: Border.all(color: MajorFitColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Indeks Kecocokan Jurusan MajorFit', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                          if (_activeRun != null)
                            Text(
                              'Algoritma v${_activeRun!['algorithm_version']} • Bobot Minat ${asDouble(_activeRun!['interest_weight']).toStringAsFixed(0)}% & Akademik ${asDouble(_activeRun!['academic_weight']).toStringAsFixed(0)}% • Dihasilkan ${formatIsoDate(_activeRun!['generated_at']?.toString(), withTime: true)}',
                              style: const TextStyle(fontSize: 12.5, color: MajorFitColors.textMuted),
                            ),
                        ],
                      ),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          if (_historyRuns.length > 1)
                            DropdownButton<int>(
                              value: asInt(_activeRun?['id']),
                              underline: const SizedBox.shrink(),
                              items: _historyRuns.map((h) {
                                return DropdownMenuItem<int>(
                                  value: asInt(h['id']),
                                  child: Text(
                                    'Riwayat #${h['id']} (v${h['algorithm_version']} • ${formatIsoDate(h['generated_at']?.toString())})',
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                );
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) _loadHistoryRun(val);
                              },
                            ),
                          ElevatedButton.icon(
                            onPressed: _generating ? null : _generateRecommendation,
                            icon: _generating
                                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : const Icon(Icons.auto_awesome_rounded, size: 18),
                            label: Text(_activeRun == null ? 'Hitung Rekomendasi' : 'Perbarui Rekomendasi'),
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (_disclaimer.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: MajorFitColors.blueLight, borderRadius: BorderRadius.circular(8)),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline, size: 16, color: MajorFitColors.blue),
                          const SizedBox(width: 8),
                          Expanded(child: Text(_disclaimer, style: const TextStyle(fontSize: 12, color: MajorFitColors.navy))),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),

            if (items.isEmpty)
              EmptyStateView(
                icon: Icons.auto_awesome_outlined,
                title: 'Belum Ada Hasil Rekomendasi',
                description: 'Klik tombol "Hitung Rekomendasi" untuk menghitung kecocokan jurusan berdasarkan hasil tes terbaru Anda.',
                actionLabel: 'Hitung Rekomendasi Sekarang',
                onAction: _generateRecommendation,
              )
            else
              ...items.map((item) {
                final majorId = asInt(item['major_id']);
                final isFav = item['is_favorited'] == true;
                final strengths = (item['supporting_strengths'] as List?)?.map((e) => e.toString()).toList() ?? [];
                final improvements = (item['improvement_areas'] as List?)?.map((e) => e.toString()).toList() ?? [];
                final careers = (item['careers'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
                final univs = (item['universities'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];

                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: MajorFitColors.surface,
                    borderRadius: BorderRadius.circular(MajorFitTheme.radiusMd),
                    border: Border.all(
                      color: asInt(item['rank']) <= 3 ? MajorFitColors.blue.withValues(alpha: 0.45) : MajorFitColors.border,
                    ),
                    boxShadow: MajorFitTheme.subtleShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: asInt(item['rank']) <= 3 ? MajorFitColors.navy : MajorFitColors.surfaceAlt,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '#${item['rank']}',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: asInt(item['rank']) <= 3 ? Colors.white : MajorFitColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item['major_name']?.toString() ?? '-', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                                Text(
                                  '${item['degree_level'] ?? 'S1'} • ${item['category'] ?? ''} • ${item['field_of_study'] ?? ''}',
                                  style: const TextStyle(fontSize: 12.5, color: MajorFitColors.textMuted),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${asDouble(item['final_score']).toStringAsFixed(1)}%',
                                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: MajorFitColors.blue),
                              ),
                              const Text('Indeks Kecocokan', style: TextStyle(fontSize: 11, color: MajorFitColors.textMuted)),
                            ],
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            tooltip: isFav ? 'Hapus dari Favorit' : 'Simpan ke Favorit',
                            onPressed: () => _toggleFavoriteMajor(majorId, isFav),
                            icon: Icon(
                              isFav ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                              color: isFav ? MajorFitColors.accentDark : MajorFitColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: ScoreProgressBar(
                              label: 'Kecocokan Minat (RIASEC)',
                              value: asDouble(item['interest_fit_score']),
                              color: MajorFitColors.blue,
                            ),
                          ),
                          const SizedBox(width: 18),
                          Expanded(
                            child: ScoreProgressBar(
                              label: 'Kecocokan Akademik',
                              value: asDouble(item['academic_fit_score']),
                              color: MajorFitColors.success,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(item['reason_summary']?.toString() ?? '', style: const TextStyle(fontSize: 13.5, height: 1.5)),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 16,
                        runSpacing: 12,
                        children: [
                          if (strengths.isNotEmpty)
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 460),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Kekuatan Pendukung:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: Color(0xFF047857))),
                                  const SizedBox(height: 4),
                                  ...strengths.map((s) => Text('• $s', style: const TextStyle(fontSize: 12.5, color: MajorFitColors.textSecondary))),
                                ],
                              ),
                            ),
                          if (improvements.isNotEmpty)
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 460),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Area Peningkatan:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: MajorFitColors.accentDark)),
                                  const SizedBox(height: 4),
                                  ...improvements.map((s) => Text('• $s', style: const TextStyle(fontSize: 12.5, color: MajorFitColors.textSecondary))),
                                ],
                              ),
                            ),
                        ],
                      ),
                      if (careers.isNotEmpty || univs.isNotEmpty) ...[
                        const Divider(height: 24),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            ...careers.take(3).map((c) => StatusBadge.neutral(c['title']?.toString() ?? '', icon: Icons.work_outline_rounded)),
                            ...univs.take(3).map((u) => StatusBadge.info(u['short_name']?.toString() ?? u['name']?.toString() ?? '', icon: Icons.account_balance_outlined)),
                            TextButton(
                              onPressed: () => _openMajorDetail(majorId),
                              child: const Text('Lihat Detail Lengkap →'),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                );
              }),
          ],
        ],
      ),
    );
  }

  Widget _buildCatalogTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 300,
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Cari jurusan atau bidang keilmuan...',
                    prefixIcon: Icon(Icons.search_rounded, size: 20),
                  ),
                  onChanged: (v) {
                    _search = v;
                    _loadMajors();
                  },
                ),
              ),
              SizedBox(
                width: 210,
                child: DropdownButtonFormField<String?>(
                  initialValue: _selectedCategory,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Kategori'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Semua Kategori', overflow: TextOverflow.ellipsis)),
                    ..._categories.map((c) => DropdownMenuItem(value: c, child: Text(c, overflow: TextOverflow.ellipsis))),
                  ],
                  onChanged: (v) {
                    setState(() => _selectedCategory = v);
                    _loadMajors();
                  },
                ),
              ),
              SizedBox(
                width: 250,
                child: DropdownButtonFormField<String?>(
                  initialValue: _selectedField,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Bidang Keilmuan'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Semua Bidang', overflow: TextOverflow.ellipsis)),
                    ..._fields.map((f) => DropdownMenuItem(value: f, child: Text(f, overflow: TextOverflow.ellipsis))),
                  ],
                  onChanged: (v) {
                    setState(() => _selectedField = v);
                    _loadMajors();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (_loadingMajors)
            const LoadingView(message: 'Memuat katalog jurusan...')
          else if (_majors.isEmpty)
            const EmptyStateView(
              icon: Icons.school_outlined,
              title: 'Jurusan Tidak Ditemukan',
              description: 'Coba ubah kata kunci pencarian atau reset filter kategori.',
            )
          else
            LayoutBuilder(
              builder: (ctx, c) {
                final cols = c.maxWidth >= 960 ? 3 : (c.maxWidth >= 600 ? 2 : 1);
                final w = (c.maxWidth - (cols - 1) * 14) / cols;
                return Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: _majors.map((m) {
                    final id = asInt(m['id']);
                    final isFav = m['is_favorited'] == true;
                    final recScore = m['recommendation_score'];

                    return SizedBox(
                      width: w,
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: MajorFitColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: MajorFitColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                StatusBadge.neutral(m['category']?.toString() ?? ''),
                                const SizedBox(width: 6),
                                if (recScore != null) StatusBadge.info('${asDouble(recScore).toStringAsFixed(0)}% Cocok'),
                                const Spacer(),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => _toggleFavoriteMajor(id, isFav),
                                  icon: Icon(
                                    isFav ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                                    color: isFav ? MajorFitColors.accentDark : MajorFitColors.textMuted,
                                    size: 20,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(m['name']?.toString() ?? '-', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                            Text(m['field_of_study']?.toString() ?? '', style: const TextStyle(fontSize: 12, color: MajorFitColors.textMuted)),
                            const SizedBox(height: 10),
                            Text(
                              m['short_description']?.toString() ?? '',
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13, color: MajorFitColors.textSecondary),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${asInt(m['careers_count'])} Profesi • ${asInt(m['study_programs_count'])} Prodi',
                                  style: const TextStyle(fontSize: 11.5, color: MajorFitColors.textMuted),
                                ),
                                TextButton(
                                  onPressed: () => _openMajorDetail(id),
                                  child: const Text('Detail'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
        ],
      ),
    );
  }
}
