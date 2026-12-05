import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';

class StudentCareersPage extends ConsumerStatefulWidget {
  const StudentCareersPage({super.key});

  @override
  ConsumerState<StudentCareersPage> createState() => _StudentCareersPageState();
}

class _StudentCareersPageState extends ConsumerState<StudentCareersPage> {
  List<Map<String, dynamic>> _careers = [];
  List<String> _categories = [];
  List<Map<String, dynamic>> _majors = [];
  String _search = '';
  String? _category;
  int? _majorId;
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
      final res = await ref.read(apiClientProvider).get('/careers', queryParameters: {
        'page': _page,
        'per_page': 18,
        if (_search.isNotEmpty) 'search': _search,
        if (_category != null) 'category': _category,
        if (_majorId != null) 'major_id': _majorId,
      });
      final filters = res['filters'] as Map<String, dynamic>? ?? {};
      final meta = res['meta'] as Map<String, dynamic>? ?? {};
      if (!mounted) return;
      setState(() {
        _careers = (res['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        _categories = (filters['categories'] as List?)?.map((e) => e.toString()).toList() ?? _categories;
        if (filters['majors'] is List) {
          _majors = (filters['majors'] as List).whereType<Map<String, dynamic>>().toList();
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

  Future<void> _toggleFav(int careerId, bool isFav) async {
    try {
      final api = ref.read(apiClientProvider);
      if (isFav) {
        await api.delete('/favorites/careers/$careerId');
        if (mounted) showAppSnack(context, 'Profesi dihapus dari favorit.');
      } else {
        await api.post('/favorites/careers', data: {'career_id': careerId});
        if (mounted) showAppSnack(context, 'Profesi disimpan ke favorit.');
      }
      _load();
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  void _openDetail(Map<String, dynamic> c) {
    final responsibilities = (c['responsibilities'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final skills = (c['required_skills'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final path = (c['career_path'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final majors = (c['majors'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];

    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680, maxHeight: 650),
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
                          Text(c['title']?.toString() ?? '', style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800)),
                          Text(c['category']?.toString() ?? '', style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
                        ],
                      ),
                    ),
                    IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close, color: Colors.white)),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c['description']?.toString() ?? '', style: const TextStyle(height: 1.55)),
                      if (responsibilities.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        const Text('Tanggung Jawab Utama', style: TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        ...responsibilities.map((r) => Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text('• $r', style: const TextStyle(color: MajorFitColors.textSecondary)),
                            )),
                      ],
                      if (skills.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        const Text('Keterampilan yang Dibutuhkan', style: TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        Wrap(spacing: 8, runSpacing: 8, children: skills.map((s) => StatusBadge.info(s)).toList()),
                      ],
                      if (c['education_requirements'] != null) ...[
                        const SizedBox(height: 16),
                        const Text('Pendidikan yang Relevan', style: TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text(c['education_requirements'].toString(), style: const TextStyle(color: MajorFitColors.textSecondary)),
                      ],
                      if (path.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        const Text('Jalur Pengembangan Karier', style: TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            for (int i = 0; i < path.length; i++) ...[
                              Chip(label: Text('${i + 1}. ${path[i]}')),
                              if (i < path.length - 1) const Icon(Icons.arrow_forward_rounded, size: 16, color: MajorFitColors.textMuted),
                            ],
                          ],
                        ),
                      ],
                      if (c['growth_outlook'] != null) ...[
                        const SizedBox(height: 16),
                        const Text('Prospek Pengembangan', style: TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text(c['growth_outlook'].toString(), style: const TextStyle(color: MajorFitColors.textSecondary)),
                      ],
                      if (majors.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        const Text('Jurusan Kuliah Berkaitan', style: TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: majors.map((m) => StatusBadge.success(m['name']?.toString() ?? '')).toList(),
                        ),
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
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: 'Eksplorasi Karier & Profesi',
            subtitle: 'Menjelajahi $_total profesi yang terhubung dengan seluruh katalog jurusan MajorFit',
            action: StatusBadge.info('Total $_total Profesi', icon: Icons.work_outline_rounded),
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
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 300,
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Cari nama profesi, bidang, atau jurusan...',
                      prefixIcon: Icon(Icons.search_rounded, size: 20),
                    ),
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
                  width: 250,
                  child: DropdownButtonFormField<String?>(
                    initialValue: _category,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Kategori Profesi'),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Semua Kategori', maxLines: 1, overflow: TextOverflow.ellipsis)),
                      ..._categories.map((c) => DropdownMenuItem(value: c, child: Text(c, maxLines: 1, overflow: TextOverflow.ellipsis))),
                    ],
                    onChanged: (v) {
                      setState(() {
                        _category = v;
                        _page = 1;
                      });
                      _load();
                    },
                  ),
                ),
                SizedBox(
                  width: 260,
                  child: DropdownButtonFormField<int?>(
                    initialValue: _majorId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Filter Jurusan Terkait'),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Semua Jurusan', maxLines: 1, overflow: TextOverflow.ellipsis)),
                      ..._majors.map((m) => DropdownMenuItem(
                            value: asInt(m['id']),
                            child: Text(m['name']?.toString() ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
                          )),
                    ],
                    onChanged: (v) {
                      setState(() {
                        _majorId = v;
                        _page = 1;
                      });
                      _load();
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (_loading)
            const LoadingView(message: 'Memuat katalog profesi...')
          else if (_error != null)
            ErrorStateView(message: _error!, onRetry: _load)
          else if (_careers.isEmpty)
            const EmptyStateView(
              icon: Icons.work_outline_rounded,
              title: 'Profesi Tidak Ditemukan',
              description: 'Ubah kata kunci pencarian atau pilih kategori profesi lainnya.',
            )
          else ...[
            LayoutBuilder(
              builder: (ctx, c) {
                final cols = c.maxWidth >= 960 ? 3 : (c.maxWidth >= 600 ? 2 : 1);
                final w = (c.maxWidth - (cols - 1) * 14) / cols;
                return Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: _careers.map((item) {
                    final id = asInt(item['id']);
                    final isFav = item['is_favorited'] == true;
                    final skills = (item['required_skills'] as List?)?.map((e) => e.toString()).take(3).toList() ?? [];
                    final majors = (item['majors'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];

                    return SizedBox(
                      width: w,
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: MajorFitColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: MajorFitColors.border),
                          boxShadow: MajorFitTheme.subtleShadow,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(child: StatusBadge.info(item['category']?.toString() ?? '')),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => _toggleFav(id, isFav),
                                  icon: Icon(
                                    isFav ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                                    color: isFav ? MajorFitColors.accentDark : MajorFitColors.textMuted,
                                    size: 20,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(item['title']?.toString() ?? '-', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 6),
                            Text(
                              item['description']?.toString() ?? '',
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13, color: MajorFitColors.textSecondary),
                            ),
                            const SizedBox(height: 12),
                            if (skills.isNotEmpty)
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: skills.map((s) => StatusBadge.neutral(s)).toList(),
                              ),
                            const Divider(height: 22),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    majors.isNotEmpty
                                        ? 'Jurusan: ${majors.map((m) => m['name']).take(2).join(', ')}'
                                        : 'Lihat jurusan relevan',
                                    style: const TextStyle(fontSize: 11.5, color: MajorFitColors.textMuted),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                TextButton(onPressed: () => _openDetail(item), child: const Text('Detail')),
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
            if (_lastPage > 1) ...[
              const SizedBox(height: 20),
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
                    Text(
                      'Halaman $_page dari $_lastPage • Total $_total profesi',
                      style: const TextStyle(fontSize: 13, color: MajorFitColors.textSecondary, fontWeight: FontWeight.w600),
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _page > 1
                              ? () {
                                  setState(() => _page--);
                                  _load();
                                }
                              : null,
                          icon: const Icon(Icons.chevron_left_rounded, size: 18),
                          label: const Text('Sebelumnya'),
                        ),
                        FilledButton.icon(
                          onPressed: _page < _lastPage
                              ? () {
                                  setState(() => _page++);
                                  _load();
                                }
                              : null,
                          icon: const Icon(Icons.chevron_right_rounded, size: 18),
                          label: const Text('Berikutnya'),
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
