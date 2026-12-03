import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';

class StudentUniversitiesPage extends ConsumerStatefulWidget {
  const StudentUniversitiesPage({super.key});

  @override
  ConsumerState<StudentUniversitiesPage> createState() => _StudentUniversitiesPageState();
}

class _StudentUniversitiesPageState extends ConsumerState<StudentUniversitiesPage> {
  List<Map<String, dynamic>> _universities = [];
  List<String> _provinces = [];
  List<String> _types = [];
  List<String> _degreeLevels = const ['S1', 'D4', 'D3', 'S2', 'S3', 'Profesi', 'Spesialis'];

  String _search = '';
  String _programSearch = '';
  String? _province;
  String? _type;
  String? _degreeLevel;
  String _sort = 'popular';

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

  void _onSearchChanged(VoidCallback apply) {
    apply();
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 320), () {
      if (mounted) {
        _page = 1;
        _load();
      }
    });
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get('/universities', queryParameters: {
        'page': _page,
        'per_page': 12,
        'sort': _sort,
        if (_search.isNotEmpty) 'search': _search,
        if (_programSearch.isNotEmpty) 'program': _programSearch,
        if (_province != null) 'province': _province,
        if (_type != null) 'type': _type,
        if (_degreeLevel != null) 'degree_level': _degreeLevel,
      });
      final filters = res['filters'] as Map<String, dynamic>? ?? {};
      final meta = res['meta'] as Map<String, dynamic>? ?? {};

      if (!mounted) return;
      setState(() {
        _universities = (res['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        _provinces = (filters['provinces'] as List?)?.map((e) => e.toString()).toList() ?? _provinces;
        _types = (filters['types'] as List?)?.map((e) => e.toString()).toList() ?? _types;
        if (filters['degree_levels'] is List) {
          _degreeLevels = (filters['degree_levels'] as List).map((e) => e.toString()).toList();
        }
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

  Future<void> _openUrl(String? url) async {
    if (url == null || url.isEmpty) return;
    final uri = Uri.tryParse(url);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _openUniversityDetail(Map<String, dynamic> summary) {
    showDialog<void>(
      context: context,
      builder: (_) => _UniversityDetailDialog(
        universityId: asInt(summary['id']),
        initialSummary: summary,
        onOpenUrl: _openUrl,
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
            title: 'Katalog Universitas & Program Studi',
            subtitle: 'Menjelajahi $_total perguruan tinggi & ribuan program studi di seluruh Indonesia (data PDDikti)',
            action: StatusBadge.info('Total $_total Kampus', icon: Icons.account_balance_rounded),
          ),
          const SizedBox(height: 16),

          // Filter Toolbar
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
                  width: 240,
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Cari nama kampus atau kota...',
                      prefixIcon: Icon(Icons.search_rounded, size: 20),
                    ),
                    onChanged: (v) => _onSearchChanged(() => _search = v.trim()),
                  ),
                ),
                SizedBox(
                  width: 220,
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Cari nama program studi...',
                      prefixIcon: Icon(Icons.school_outlined, size: 20),
                    ),
                    onChanged: (v) => _onSearchChanged(() => _programSearch = v.trim()),
                  ),
                ),
                SizedBox(
                  width: 175,
                  child: DropdownButtonFormField<String?>(
                    initialValue: _degreeLevel,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Jenjang'),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Semua Jenjang', maxLines: 1, overflow: TextOverflow.ellipsis)),
                      ..._degreeLevels.map((d) => DropdownMenuItem(value: d, child: Text(d, maxLines: 1, overflow: TextOverflow.ellipsis))),
                    ],
                    onChanged: (v) {
                      setState(() {
                        _degreeLevel = v;
                        _page = 1;
                      });
                      _load();
                    },
                  ),
                ),
                SizedBox(
                  width: 235,
                  child: DropdownButtonFormField<String?>(
                    initialValue: _province,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Provinsi'),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Semua Provinsi', maxLines: 1, overflow: TextOverflow.ellipsis)),
                      ..._provinces.map((p) => DropdownMenuItem(value: p, child: Text(p, maxLines: 1, overflow: TextOverflow.ellipsis))),
                    ],
                    onChanged: (v) {
                      setState(() {
                        _province = v;
                        _page = 1;
                      });
                      _load();
                    },
                  ),
                ),
                SizedBox(
                  width: 175,
                  child: DropdownButtonFormField<String?>(
                    initialValue: _type,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Jenis PT'),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Semua Jenis', maxLines: 1, overflow: TextOverflow.ellipsis)),
                      ..._types.map((t) => DropdownMenuItem(value: t, child: Text(t, maxLines: 1, overflow: TextOverflow.ellipsis))),
                    ],
                    onChanged: (v) {
                      setState(() {
                        _type = v;
                        _page = 1;
                      });
                      _load();
                    },
                  ),
                ),
                SizedBox(
                  width: 205,
                  child: DropdownButtonFormField<String>(
                    initialValue: _sort,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Urutkan'),
                    items: const [
                      DropdownMenuItem(value: 'popular', child: Text('Prodi Terbanyak', maxLines: 1, overflow: TextOverflow.ellipsis)),
                      DropdownMenuItem(value: 'name', child: Text('Nama (A–Z)', maxLines: 1, overflow: TextOverflow.ellipsis)),
                    ],
                    onChanged: (v) {
                      setState(() {
                        _sort = v ?? 'popular';
                        _page = 1;
                      });
                      _load();
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          if (_loading)
            const LoadingView(message: 'Memuat katalog perguruan tinggi...')
          else if (_error != null)
            ErrorStateView(message: _error!, onRetry: _load)
          else if (_universities.isEmpty)
            const EmptyStateView(
              icon: Icons.account_balance_outlined,
              title: 'Universitas Tidak Ditemukan',
              description: 'Coba ubah filter provinsi, jenjang, jenis perguruan tinggi, atau kata kunci pencarian.',
            )
          else ...[
            LayoutBuilder(
              builder: (ctx, c) {
                final cols = c.maxWidth >= 960 ? 2 : 1;
                final w = (c.maxWidth - (cols - 1) * 14) / cols;
                return Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: _universities.map((u) {
                    final programs = (u['study_programs'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
                    final totalProdi = asInt(u['study_programs_count']);
                    return SizedBox(
                      width: w,
                      child: Container(
                        padding: const EdgeInsets.all(20),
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
                                Container(
                                  width: 46,
                                  height: 46,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: u['type'] == 'PTN' ? MajorFitColors.navy : MajorFitColors.blue,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 4),
                                    child: Text(
                                      u['short_name']?.toString() ?? 'PT',
                                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        u['name']?.toString() ?? '',
                                        style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        '${u['location_city'] ?? ''}, ${u['location_province'] ?? ''}'
                                        '${u['lldikti_region'] != null ? ' • ${u['lldikti_region']}' : ''}',
                                        style: const TextStyle(fontSize: 12, color: MajorFitColors.textMuted),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                StatusBadge.info(u['type']?.toString() ?? ''),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              u['description']?.toString() ?? '',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12.5, color: MajorFitColors.textSecondary),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                ...programs.take(4).map((sp) => StatusBadge.neutral('${sp['degree_level']} ${sp['name']}')),
                                if (totalProdi > 4) StatusBadge.info('+${totalProdi - 4} prodi lainnya'),
                              ],
                            ),
                            const Divider(height: 22),
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                Text(
                                  '$totalProdi Program Studi',
                                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: MajorFitColors.navy),
                                ),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    if (u['official_website'] != null)
                                      TextButton.icon(
                                        onPressed: () => _openUrl(u['official_website']?.toString()),
                                        icon: const Icon(Icons.open_in_new_rounded, size: 15),
                                        label: const Text('Website'),
                                      ),
                                    FilledButton(
                                      onPressed: () => _openUniversityDetail(u),
                                      child: const Text('Lihat Semua Prodi'),
                                    ),
                                  ],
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
            const SizedBox(height: 20),

            // Pagination Bar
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
                    Text(
                      'Halaman $_page dari $_lastPage • Total $_total perguruan tinggi',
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
      ),
    );
  }
}

class _UniversityDetailDialog extends ConsumerStatefulWidget {
  final int universityId;
  final Map<String, dynamic> initialSummary;
  final Future<void> Function(String?) onOpenUrl;

  const _UniversityDetailDialog({
    required this.universityId,
    required this.initialSummary,
    required this.onOpenUrl,
  });

  @override
  ConsumerState<_UniversityDetailDialog> createState() => _UniversityDetailDialogState();
}

class _UniversityDetailDialogState extends ConsumerState<_UniversityDetailDialog> {
  Map<String, dynamic>? _detail;
  List<Map<String, dynamic>> _allPrograms = [];
  String _search = '';
  String? _degree;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get('/universities/${widget.universityId}');
      final data = res['data'] as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _detail = data;
        _allPrograms = (data['study_programs'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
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

  @override
  Widget build(BuildContext context) {
    final u = _detail ?? widget.initialSummary;
    final availableDegrees = _allPrograms
        .map((p) => p['degree_level']?.toString() ?? '')
        .where((d) => d.isNotEmpty)
        .toSet()
        .toList();

    final filteredPrograms = _allPrograms.where((sp) {
      if (_degree != null && sp['degree_level']?.toString() != _degree) return false;
      if (_search.isNotEmpty) {
        final q = _search.toLowerCase();
        final name = sp['name']?.toString().toLowerCase() ?? '';
        final majorName = (sp['major'] as Map?)?['name']?.toString().toLowerCase() ?? '';
        return name.contains(q) || majorName.contains(q);
      }
      return true;
    }).toList();

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 780, maxHeight: 700),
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
                        Text(u['name']?.toString() ?? '', style: const TextStyle(color: Colors.white, fontSize: 18.5, fontWeight: FontWeight.w800)),
                        Text(
                          '${u['type'] ?? ''} • ${u['location_city'] ?? ''}, ${u['location_province'] ?? ''}'
                          '${u['lldikti_region'] != null ? ' • ${u['lldikti_region']}' : ''}',
                          style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close, color: Colors.white)),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const LoadingView(message: 'Memuat seluruh program studi...')
                  : _error != null
                      ? ErrorStateView(message: _error!, onRetry: _fetch)
                      : Padding(
                          padding: const EdgeInsets.all(22),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(u['description']?.toString() ?? '', style: const TextStyle(fontSize: 13.5, height: 1.5)),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 10,
                                runSpacing: 8,
                                children: [
                                  if (u['official_website'] != null)
                                    OutlinedButton.icon(
                                      onPressed: () => widget.onOpenUrl(u['official_website']?.toString()),
                                      icon: const Icon(Icons.open_in_new_rounded, size: 15),
                                      label: Text(u['official_website'].toString()),
                                    ),
                                  OutlinedButton.icon(
                                    onPressed: () => widget.onOpenUrl('https://pddikti.kemdiktisaintek.go.id'),
                                    icon: const Icon(Icons.verified_outlined, size: 15),
                                    label: const Text('Verifikasi di PDDikti'),
                                  ),
                                ],
                              ),
                              const Divider(height: 22),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    'Program Studi (${filteredPrograms.length} / ${_allPrograms.length})',
                                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                                  ),
                                  SizedBox(
                                    width: 240,
                                    child: TextField(
                                      decoration: const InputDecoration(
                                        isDense: true,
                                        hintText: 'Filter prodi di kampus ini...',
                                        prefixIcon: Icon(Icons.search_rounded, size: 18),
                                      ),
                                      onChanged: (v) => setState(() => _search = v.trim()),
                                    ),
                                  ),
                                ],
                              ),
                              if (availableDegrees.length > 1) ...[
                                const SizedBox(height: 10),
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.only(right: 6),
                                        child: ChoiceChip(
                                          label: const Text('Semua Jenjang'),
                                          selected: _degree == null,
                                          onSelected: (_) => setState(() => _degree = null),
                                        ),
                                      ),
                                      ...availableDegrees.map((d) => Padding(
                                            padding: const EdgeInsets.only(right: 6),
                                            child: ChoiceChip(
                                              label: Text(d),
                                              selected: _degree == d,
                                              onSelected: (_) => setState(() => _degree = d),
                                            ),
                                          )),
                                    ],
                                  ),
                                ),
                              ],
                              const SizedBox(height: 12),
                              Expanded(
                                child: filteredPrograms.isEmpty
                                    ? const Center(
                                        child: Text('Tidak ada program studi yang sesuai filter.', style: TextStyle(color: MajorFitColors.textMuted)),
                                      )
                                    : ListView.separated(
                                        itemCount: filteredPrograms.length,
                                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                                        itemBuilder: (_, idx) {
                                          final sp = filteredPrograms[idx];
                                          final major = sp['major'] as Map<String, dynamic>?;
                                          return Container(
                                            padding: const EdgeInsets.all(12),
                                            decoration: BoxDecoration(
                                              color: MajorFitColors.background,
                                              borderRadius: BorderRadius.circular(10),
                                              border: Border.all(color: MajorFitColors.border),
                                            ),
                                            child: Row(
                                              children: [
                                                StatusBadge.info(sp['degree_level']?.toString() ?? 'S1'),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(sp['name']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                                                      if (sp['faculty'] != null)
                                                        Text(sp['faculty'].toString(), style: const TextStyle(fontSize: 12, color: MajorFitColors.textMuted)),
                                                    ],
                                                  ),
                                                ),
                                                if (major != null) ...[
                                                  const SizedBox(width: 8),
                                                  StatusBadge.success('Jurusan: ${major['name']}'),
                                                ],
                                              ],
                                            ),
                                          );
                                        },
                                      ),
                              ),
                            ],
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
