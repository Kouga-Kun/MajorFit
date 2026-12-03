import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';

class StudentScholarshipsPage extends ConsumerStatefulWidget {
  const StudentScholarshipsPage({super.key});

  @override
  ConsumerState<StudentScholarshipsPage> createState() => _StudentScholarshipsPageState();
}

class _StudentScholarshipsPageState extends ConsumerState<StudentScholarshipsPage> {
  List<Map<String, dynamic>> _items = [];
  List<String> _categories = [];
  String _search = '';
  String? _category;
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
      final res = await ref.read(apiClientProvider).get('/scholarships', queryParameters: {
        'per_page': 50,
        if (_search.isNotEmpty) 'search': _search,
        if (_category != null) 'category': _category,
        if (_status != null) 'status': _status,
      });
      final filters = res['filters'] as Map<String, dynamic>? ?? {};
      if (!mounted) return;
      setState(() {
        _items = (res['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        _categories = (filters['categories'] as List?)?.map((e) => e.toString()).toList() ?? [];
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

  Future<void> _toggleFav(int id, bool isFav) async {
    try {
      final api = ref.read(apiClientProvider);
      if (isFav) {
        await api.delete('/favorites/scholarships/$id');
        if (mounted) showAppSnack(context, 'Beasiswa dihapus dari favorit.');
      } else {
        await api.post('/favorites/scholarships', data: {'scholarship_id': id});
        if (mounted) showAppSnack(context, 'Beasiswa disimpan ke favorit.');
      }
      _load();
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _openUrl(String? url) async {
    if (url == null || url.isEmpty) return;
    final uri = Uri.tryParse(url);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  StatusBadge _statusBadge(String status) {
    return switch (status) {
      'open' => StatusBadge.success('Dibuka'),
      'upcoming' => StatusBadge.warning('Segera Dibuka'),
      'closed' => StatusBadge.error('Ditutup'),
      _ => StatusBadge.neutral(status),
    };
  }

  void _openDetail(Map<String, dynamic> s) {
    final reqs = (s['requirements'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final elig = (s['eligibility_criteria'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final benefits = (s['benefits'] as List?)?.map((e) => e.toString()).toList() ?? [];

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
                          Text(s['name']?.toString() ?? '', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                          Text('${s['provider'] ?? ''} • ${s['education_level'] ?? ''}', style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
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
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          _statusBadge(s['status']?.toString() ?? ''),
                          StatusBadge.info(s['category']?.toString() ?? ''),
                          if (s['deadline'] != null) StatusBadge.warning('Deadline: ${s['deadline']}'),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(s['description']?.toString() ?? '', style: const TextStyle(height: 1.55)),
                      if (benefits.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        const Text('Manfaat Beasiswa', style: TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        ...benefits.map((b) => Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('• $b'))),
                      ],
                      if (reqs.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        const Text('Persyaratan Umum', style: TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        ...reqs.map((r) => Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('• $r'))),
                      ],
                      if (elig.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        const Text('Kriteria Penerima', style: TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        ...elig.map((e) => Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('• $e'))),
                      ],
                      const SizedBox(height: 16),
                      Text(
                        'Terakhir diperbarui: ${formatIsoDate(s['last_verified_at']?.toString(), withTime: true)}. Selalu verifikasi ketentuan dan tenggat resmi pada situs penyelenggara.',
                        style: const TextStyle(fontSize: 12, color: MajorFitColors.textMuted),
                      ),
                      if (s['official_website'] != null) ...[
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () => _openUrl(s['official_website']?.toString()),
                          icon: const Icon(Icons.open_in_new_rounded, size: 16),
                          label: const Text('Kunjungi Website Resmi Penyelenggara'),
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
          const SectionHeader(
            title: 'Katalog Beasiswa Pendidikan',
            subtitle: 'Temukan peluang pendanaan kuliah resmi dan simpan beasiswa incaran Anda',
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(
                width: 280,
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Cari nama beasiswa atau penyelenggara...',
                    prefixIcon: Icon(Icons.search_rounded, size: 20),
                  ),
                  onChanged: (v) {
                    _search = v;
                    _load();
                  },
                ),
              ),
              SizedBox(
                width: 210,
                child: DropdownButtonFormField<String?>(
                  initialValue: _category,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Kategori'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Semua Kategori', overflow: TextOverflow.ellipsis)),
                    ..._categories.map((c) => DropdownMenuItem(value: c, child: Text(c, overflow: TextOverflow.ellipsis))),
                  ],
                  onChanged: (v) {
                    setState(() => _category = v);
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
                    DropdownMenuItem(value: null, child: Text('Semua Status', overflow: TextOverflow.ellipsis)),
                    DropdownMenuItem(value: 'open', child: Text('Dibuka', overflow: TextOverflow.ellipsis)),
                    DropdownMenuItem(value: 'upcoming', child: Text('Segera Dibuka', overflow: TextOverflow.ellipsis)),
                    DropdownMenuItem(value: 'closed', child: Text('Ditutup', overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (v) {
                    setState(() => _status = v);
                    _load();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (_loading)
            const LoadingView(message: 'Memuat daftar beasiswa...')
          else if (_error != null)
            ErrorStateView(message: _error!, onRetry: _load)
          else if (_items.isEmpty)
            const EmptyStateView(
              icon: Icons.card_giftcard_outlined,
              title: 'Beasiswa Tidak Ditemukan',
              description: 'Belum ada data beasiswa yang sesuai dengan filter Anda.',
            )
          else
            LayoutBuilder(
              builder: (ctx, c) {
                final cols = c.maxWidth >= 960 ? 2 : 1;
                final w = (c.maxWidth - (cols - 1) * 14) / cols;
                return Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: _items.map((s) {
                    final id = asInt(s['id']);
                    final isFav = s['is_favorited'] == true;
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
                                _statusBadge(s['status']?.toString() ?? ''),
                                const SizedBox(width: 8),
                                StatusBadge.neutral(s['category']?.toString() ?? ''),
                                const Spacer(),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => _toggleFav(id, isFav),
                                  icon: Icon(
                                    isFav ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                                    color: isFav ? MajorFitColors.accentDark : MajorFitColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(s['name']?.toString() ?? '', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                            Text(
                              '${s['provider'] ?? ''} • ${s['education_level'] ?? ''}',
                              style: const TextStyle(fontSize: 12.5, color: MajorFitColors.textMuted),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              s['description']?.toString() ?? '',
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13, color: MajorFitColors.textSecondary),
                            ),
                            const Divider(height: 22),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Deadline: ${s['deadline'] ?? 'Cek situs resmi'}',
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: MajorFitColors.navy),
                                ),
                                FilledButton(
                                  onPressed: () => _openDetail(s),
                                  child: const Text('Lihat Syarat'),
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
