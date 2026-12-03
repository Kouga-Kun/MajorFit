import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';

class RiasecTestPage extends ConsumerStatefulWidget {
  const RiasecTestPage({super.key});

  @override
  ConsumerState<RiasecTestPage> createState() => _RiasecTestPageState();
}

class _RiasecTestPageState extends ConsumerState<RiasecTestPage> {
  Map<String, dynamic>? _assessment;
  Map<String, dynamic>? _attempt;
  List<Map<String, dynamic>> _questions = [];
  final Map<int, int> _answers = {}; // question_id -> likert 1..5
  int _currentIndex = 0;
  bool _loading = true;
  bool _saving = false;
  bool _submitting = false;
  String? _error;

  static const _likertScale = [
    (1, 'Sangat Tidak Sesuai'),
    (2, 'Tidak Sesuai'),
    (3, 'Netral'),
    (4, 'Sesuai'),
    (5, 'Sangat Sesuai'),
  ];

  @override
  void initState() {
    super.initState();
    _loadAssessment();
  }

  Future<void> _loadAssessment() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get('/assessments', queryParameters: {'type': 'riasec'});
      final list = (res['data'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
      if (!mounted) return;
      setState(() {
        _assessment = list.isNotEmpty ? list.first : null;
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

  Future<void> _startOrResume({bool forceNew = false}) async {
    if (_assessment == null) return;
    setState(() => _loading = true);
    try {
      final id = asInt(_assessment!['id']);
      final res = await ref.read(apiClientProvider).post(
        '/assessments/$id/attempts',
        data: {'force_new': forceNew},
      );
      final data = res['data'] as Map<String, dynamic>;
      final qs = (data['questions'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
      final savedAnswers = (data['answers'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];

      _answers.clear();
      for (final a in savedAnswers) {
        final qId = asInt(a['question_id']);
        final val = asInt(a['likert_value']);
        if (qId > 0 && val >= 1 && val <= 5) {
          _answers[qId] = val;
        }
      }

      if (!mounted) return;
      setState(() {
        _attempt = data;
        _questions = qs;
        _currentIndex = asInt(data['current_question_index']).clamp(0, qs.isEmpty ? 0 : qs.length - 1);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showAppSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _selectAnswer(int questionId, int value) async {
    setState(() {
      _answers[questionId] = value;
      _saving = true;
    });

    try {
      final attemptId = asInt(_attempt!['id']);
      await ref.read(apiClientProvider).put('/attempts/$attemptId/answers', data: {
        'current_question_index': _currentIndex,
        'answers': [
          {'question_id': questionId, 'likert_value': value},
        ],
      });
    } catch (e) {
      if (mounted) showAppSnack(context, 'Gagal menyimpan otomatis: $e', isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _confirmAndSubmit() async {
    final unanswered = _questions.length - _answers.length;
    if (unanswered > 0) {
      showAppSnack(context, 'Masih ada $unanswered pernyataan yang belum dijawab.', isError: true);
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Kirim Jawaban Tes RIASEC?'),
        content: const Text(
          'Semua pernyataan telah dijawab. Setelah dikirim, sistem akan menghitung skor keenam dimensi RIASEC dan menyimpan hasilnya ke riwayat Anda.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Periksa Lagi')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Ya, Kirim & Hitung Hasil')),
        ],
      ),
    );

    if (confirmed != true || _attempt == null) return;

    setState(() => _submitting = true);
    try {
      final attemptId = asInt(_attempt!['id']);
      await ref.read(apiClientProvider).post('/attempts/$attemptId/submit');
      if (!mounted) return;
      showAppSnack(context, 'Tes Minat RIASEC berhasil diselesaikan!');
      context.go('/student/results');
    } catch (e) {
      if (!mounted) return;
      showAppSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const LoadingView(message: 'Memuat Tes Minat RIASEC...');
    if (_error != null) return ErrorStateView(message: _error!, onRetry: _loadAssessment);
    if (_assessment == null) {
      return const EmptyStateView(
        icon: Icons.psychology_outlined,
        title: 'Tes RIASEC Belum Tersedia',
        description: 'Belum ada instrumen Tes Minat RIASEC aktif di sistem. Hubungi administrator MajorFit.',
      );
    }

    if (_attempt == null) return _buildIntroView();
    return _buildQuizView();
  }

  Widget _buildIntroView() {
    final domains = (_assessment!['domains'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final inProgress = _assessment!['in_progress_attempt'] as Map<String, dynamic>?;
    final latestResult = _assessment!['latest_result'] as Map<String, dynamic>?;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: MajorFitColors.surface,
              borderRadius: BorderRadius.circular(MajorFitTheme.radiusLg),
              border: Border.all(color: MajorFitColors.border),
              boxShadow: MajorFitTheme.subtleShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    StatusBadge.info('Versi v${_assessment!['version'] ?? 1}'),
                    StatusBadge.neutral('${_assessment!['questions_count'] ?? 0} Pernyataan Skala Likert 1–5'),
                    StatusBadge.success('Auto-Save Aktif', icon: Icons.cloud_done_outlined),
                  ],
                ),
                const SizedBox(height: 16),
                Text(_assessment!['title']?.toString() ?? 'Tes Minat RIASEC', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text(
                  _assessment!['description']?.toString() ?? '',
                  style: const TextStyle(color: MajorFitColors.textSecondary, height: 1.55),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: MajorFitColors.blueLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.info_outline_rounded, color: MajorFitColors.blue),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Petunjuk Pengerjaan', style: TextStyle(fontWeight: FontWeight.w700, color: MajorFitColors.navy)),
                            const SizedBox(height: 4),
                            Text(
                              _assessment!['instructions']?.toString() ?? '',
                              style: const TextStyle(fontSize: 13.5, color: MajorFitColors.textPrimary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (inProgress != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: MajorFitColors.warningSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.history_toggle_off_rounded, color: MajorFitColors.accentDark),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Anda memiliki percobaan belum selesai (${inProgress['answered_count']} terjawab). Anda dapat melanjutkannya tanpa mengulang.',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (latestResult != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    'Hasil terakhir Anda: Kode ${latestResult['riasec_code'] ?? '-'} pada ${formatIsoDate(latestResult['calculated_at']?.toString(), withTime: true)}. Mengikuti tes ulang akan tersimpan sebagai riwayat baru.',
                    style: const TextStyle(fontSize: 13, color: MajorFitColors.textMuted),
                  ),
                ],
                const SizedBox(height: 22),
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () => _startOrResume(forceNew: false),
                      icon: Icon(inProgress != null ? Icons.play_arrow_rounded : Icons.rocket_launch_outlined, size: 18),
                      label: Text(inProgress != null ? 'Lanjutkan Tes RIASEC' : 'Mulai Tes Minat RIASEC'),
                    ),
                    if (inProgress != null)
                      OutlinedButton.icon(
                        onPressed: () => _startOrResume(forceNew: true),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Mulai Percobaan Baru'),
                      ),
                    if (latestResult != null)
                      OutlinedButton.icon(
                        onPressed: () => context.go('/student/results'),
                        icon: const Icon(Icons.assessment_outlined, size: 18),
                        label: const Text('Lihat Hasil Terakhir'),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: '6 Dimensi Minat RIASEC yang Diukur'),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (ctx, c) {
              final cols = c.maxWidth >= 900 ? 3 : (c.maxWidth >= 560 ? 2 : 1);
              final w = (c.maxWidth - (cols - 1) * 12) / cols;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: domains.map((d) {
                  final code = d['code']?.toString() ?? '';
                  final color = MajorFitColors.riasecColors[code] ?? MajorFitColors.blue;
                  return SizedBox(
                    width: w,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: MajorFitColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: MajorFitColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          StatusBadge(label: '$code • ${d['name']}', color: color),
                          const SizedBox(height: 8),
                          Text(
                            d['description']?.toString() ?? '',
                            style: const TextStyle(fontSize: 13, color: MajorFitColors.textSecondary),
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

  Widget _buildQuizView() {
    if (_questions.isEmpty) {
      return const EmptyStateView(
        icon: Icons.help_outline,
        title: 'Belum Ada Pertanyaan',
        description: 'Instrumen tes ini belum memiliki pertanyaan aktif.',
      );
    }

    final question = _questions[_currentIndex];
    final questionId = asInt(question['id']);
    final selectedVal = _answers[questionId];
    final progress = _answers.length / _questions.length;
    final isWide = MediaQuery.of(context).size.width >= 960;

    final questionCard = Container(
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: MajorFitColors.surface,
        borderRadius: BorderRadius.circular(MajorFitTheme.radiusLg),
        border: Border.all(color: MajorFitColors.border),
        boxShadow: MajorFitTheme.subtleShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              StatusBadge.info('Pertanyaan ${_currentIndex + 1} dari ${_questions.length}'),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_saving)
                    const Text('Menyimpan...', style: TextStyle(fontSize: 12, color: MajorFitColors.textMuted))
                  else
                    const Row(
                      children: [
                        Icon(Icons.cloud_done_outlined, size: 15, color: MajorFitColors.success),
                        SizedBox(width: 4),
                        Text('Tersimpan', style: TextStyle(fontSize: 12, color: MajorFitColors.success)),
                      ],
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: MajorFitColors.surfaceAlt,
              valueColor: const AlwaysStoppedAnimation<Color>(MajorFitColors.blue),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${_answers.length} dari ${_questions.length} pernyataan telah dijawab (${(progress * 100).toStringAsFixed(0)}%)',
            style: const TextStyle(fontSize: 12, color: MajorFitColors.textMuted),
          ),
          const SizedBox(height: 24),
          Text(
            question['question_text']?.toString() ?? '',
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: MajorFitColors.textPrimary, height: 1.45),
          ),
          const SizedBox(height: 24),
          ..._likertScale.map((entry) {
            final val = entry.$1;
            final label = entry.$2;
            final isSelected = selectedVal == val;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _selectAnswer(questionId, val),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: isSelected ? MajorFitColors.blueLight : MajorFitColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? MajorFitColors.blue : MajorFitColors.border,
                      width: isSelected ? 1.8 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isSelected ? MajorFitColors.blue : MajorFitColors.surface,
                          shape: BoxShape.circle,
                          border: Border.all(color: isSelected ? MajorFitColors.blue : MajorFitColors.borderStrong),
                        ),
                        child: Text(
                          '$val',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: isSelected ? Colors.white : MajorFitColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          label,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: isSelected ? MajorFitColors.navy : MajorFitColors.textPrimary,
                          ),
                        ),
                      ),
                      if (isSelected) const Icon(Icons.check_circle_rounded, color: MajorFitColors.blue, size: 20),
                    ],
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              OutlinedButton.icon(
                onPressed: _currentIndex > 0 ? () => setState(() => _currentIndex--) : null,
                icon: const Icon(Icons.arrow_back_rounded, size: 18),
                label: const Text('Sebelumnya'),
              ),
              if (_currentIndex < _questions.length - 1)
                FilledButton.icon(
                  onPressed: () => setState(() => _currentIndex++),
                  icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                  label: const Text('Selanjutnya'),
                )
              else
                ElevatedButton.icon(
                  onPressed: _submitting ? null : _confirmAndSubmit,
                  icon: _submitting
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.check_circle_outline_rounded, size: 18),
                  label: const Text('Kirim & Hitung Hasil'),
                ),
            ],
          ),
        ],
      ),
    );

    final navigatorCard = Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: MajorFitColors.surface,
        borderRadius: BorderRadius.circular(MajorFitTheme.radiusMd),
        border: Border.all(color: MajorFitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Navigasi Pernyataan', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(_questions.length, (i) {
              final qId = asInt(_questions[i]['id']);
              final answered = _answers.containsKey(qId);
              final isCurrent = i == _currentIndex;
              return InkWell(
                onTap: () => setState(() => _currentIndex = i),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: 38,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isCurrent
                        ? MajorFitColors.navy
                        : answered
                            ? MajorFitColors.successSoft
                            : MajorFitColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isCurrent
                          ? MajorFitColors.navy
                          : answered
                              ? MajorFitColors.success
                              : MajorFitColors.border,
                    ),
                  ),
                  child: Text(
                    '${i + 1}',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: isCurrent
                          ? Colors.white
                          : answered
                              ? const Color(0xFF047857)
                              : MajorFitColors.textSecondary,
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: _submitting ? null : _confirmAndSubmit,
            icon: const Icon(Icons.send_rounded, size: 16),
            label: Text('Kirim Jawaban (${_answers.length}/${_questions.length})'),
          ),
        ],
      ),
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: isWide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 7, child: questionCard),
                const SizedBox(width: 20),
                Expanded(flex: 3, child: navigatorCard),
              ],
            )
          : Column(
              children: [
                questionCard,
                const SizedBox(height: 16),
                navigatorCard,
              ],
            ),
    );
  }
}
