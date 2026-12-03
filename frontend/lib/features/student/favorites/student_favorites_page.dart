import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';

class StudentFavoritesPage extends ConsumerStatefulWidget {
  const StudentFavoritesPage({super.key});

  @override
  ConsumerState<StudentFavoritesPage> createState() => _StudentFavoritesPageState();
}

class _StudentFavoritesPageState extends ConsumerState<StudentFavoritesPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  List<Map<String, dynamic>> _majors = [];
  List<Map<String, dynamic>> _careers = [];
  List<Map<String, dynamic>> _scholarships = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get('/favorites');
      final data = res['data'] as Map<String, dynamic>? ?? {};
      if (!mounted) return;
      setState(() {
        _majors = (data['majors'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        _careers = (data['careers'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        _scholarships = (data['scholarships'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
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

  Future<void> _remove(String type, int id) async {
    try {
      await ref.read(apiClientProvider).delete('/favorites/$type/$id');
      if (mounted) showAppSnack(context, 'Item dihapus dari favorit.');
      _load();
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const LoadingView(message: 'Memuat daftar favorit...');
    if (_error != null) return ErrorStateView(message: _error!, onRetry: _load);

    return Column(
      children: [
        Container(
          color: MajorFitColors.surface,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: TabBar(
            controller: _tabController,
            labelColor: MajorFitColors.navy,
            indicatorColor: MajorFitColors.blue,
            tabs: [
              Tab(text: 'Jurusan (${_majors.length})'),
              Tab(text: 'Profesi (${_careers.length})'),
              Tab(text: 'Beasiswa (${_scholarships.length})'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildList(
                items: _majors,
                emptyTitle: 'Belum Ada Jurusan Favorit',
                emptyDesc: 'Simpan jurusan yang menarik dari halaman Rekomendasi & Katalog Jurusan.',
                emptyAction: 'Jelajahi Jurusan',
                emptyRoute: '/student/recommendations',
                titleKey: 'name',
                subtitleBuilder: (m) => '${m['category'] ?? ''} • ${m['field_of_study'] ?? ''}',
                descKey: 'short_description',
                onRemove: (id) => _remove('majors', id),
              ),
              _buildList(
                items: _careers,
                emptyTitle: 'Belum Ada Profesi Favorit',
                emptyDesc: 'Simpan profesi impian Anda dari halaman Eksplorasi Karier.',
                emptyAction: 'Eksplorasi Karier',
                emptyRoute: '/student/careers',
                titleKey: 'title',
                subtitleBuilder: (c) => c['category']?.toString() ?? '',
                descKey: 'description',
                onRemove: (id) => _remove('careers', id),
              ),
              _buildList(
                items: _scholarships,
                emptyTitle: 'Belum Ada Beasiswa Favorit',
                emptyDesc: 'Simpan program beasiswa yang ingin Anda pantau dari halaman Beasiswa.',
                emptyAction: 'Lihat Beasiswa',
                emptyRoute: '/student/scholarships',
                titleKey: 'name',
                subtitleBuilder: (s) => '${s['provider'] ?? ''} • Deadline: ${s['deadline'] ?? '-'}',
                descKey: 'description',
                onRemove: (id) => _remove('scholarships', id),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildList({
    required List<Map<String, dynamic>> items,
    required String emptyTitle,
    required String emptyDesc,
    required String emptyAction,
    required String emptyRoute,
    required String titleKey,
    required String Function(Map<String, dynamic>) subtitleBuilder,
    required String descKey,
    required Future<void> Function(int id) onRemove,
  }) {
    if (items.isEmpty) {
      return EmptyStateView(
        icon: Icons.bookmark_border_rounded,
        title: emptyTitle,
        description: emptyDesc,
        actionLabel: emptyAction,
        onAction: () => context.go(emptyRoute),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(24),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (ctx, i) {
        final item = items[i];
        return Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: MajorFitColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: MajorFitColors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item[titleKey]?.toString() ?? '-', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(subtitleBuilder(item), style: const TextStyle(fontSize: 12.5, color: MajorFitColors.textMuted)),
                    const SizedBox(height: 8),
                    Text(
                      item[descKey]?.toString() ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, color: MajorFitColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: () => onRemove(asInt(item['id'])),
                style: OutlinedButton.styleFrom(
                  foregroundColor: MajorFitColors.error,
                  side: BorderSide(color: MajorFitColors.error.withValues(alpha: 0.3)),
                ),
                icon: const Icon(Icons.bookmark_remove_outlined, size: 18),
                label: const Text('Hapus'),
              ),
            ],
          ),
        );
      },
    );
  }
}
