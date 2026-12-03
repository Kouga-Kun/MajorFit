import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';

class AcademicTestPage extends ConsumerStatefulWidget {
  const AcademicTestPage({super.key});

  @override
  ConsumerState<AcademicTestPage> createState() => _AcademicTestPageState();
}

class _AcademicTestPageState extends ConsumerState<AcademicTestPage> {
  Map<String, dynamic>? _assessment;
  Map<String, dynamic>? _attempt;
  List<Map<String, dynamic>> _questions = [];
  final Map<int, int> _selectedOptions = {}; // question_id -> option_id
  int _currentIndex = 0;
  int _remainingSeconds = 0;
  Timer? _timer;
  bool _loading = true;
  bool _saving = false;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAssessment();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadAssessment() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get('/assessments', queryParameters: {'type': 'academic'});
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

  void _startTimer(int seconds) {
    _timer?.cancel();
    _remainingSeconds = seconds;
    if (seconds <= 0) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        setState(() => _remainingSeconds = 0);
        _submitAttempt(autoTriggered: true);
      } else {
        setState(() => _remainingSeconds--);
      }
    });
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
      final saved = (data['answers'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];

      _selectedOptions.clear();
      for (final a in saved) {
        final qId = asInt(a['question_id']);
        final optId = asInt(a['option_id']);
        if (qId > 0 && optId > 0) {
          _selectedOptions[qId] = optId;
        }
      }

      if (!mounted) return;
      setState(() {
        _attempt = data;
        _questions = qs;
        _currentIndex = asInt(data['current_question_index']).clamp(0, qs.isEmpty ? 0 : qs.length - 1);
        _loading = false;
      });

      final remaining = data['remaining_seconds'];
      if (remaining is num && remaining > 0) {
        _startTimer(remaining.toInt());
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showAppSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _selectOption(int questionId, int optionId) async {
    setState(() {
      _selectedOptions[questionId] = optionId;
      _saving = true;
    });
    try {
      final attemptId = asInt(_attempt!['id']);
      await ref.read(apiClientProvider).put('/attempts/$attemptId/answers', data: {
        'current_question_index': _currentIndex,
        'answers': [
          {'question_id': questionId, 'option_id': optionId},
        ],
      });
    } catch (e) {
      if (mounted) showAppSnack(context, 'Gagal menyimpan jawaban: $e', isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _submitAttempt({bool autoTriggered = false}) async {
    if (_submitting || _attempt == null) return;

    if (!autoTriggered) {
      final unanswered = _questions.length - _selectedOptions.length;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Kirim Jawaban Tes Akademik?'),
          content: Text(
            unanswered > 0
                ? 'Masih ada $unanswered soal yang belum dijawab. Soal kosong akan bernilai 0. Yakin ingin mengakhiri tes sekarang?'
                : 'Seluruh ${_questions.length} soal telah dijawab. Jawaban akan dinilai otomatis di server MajorFit.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Ya, Kumpulkan')),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    _timer?.cancel();
    setState(() => _submitting = true);
    try {
      final attemptId = asInt(_attempt!['id']);
      await ref.read(apiClientProvider).post('/attempts/$attemptId/submit');
      if (!mounted) return;
      showAppSnack(
        context,
        autoTriggered
            ? 'Waktu habis! Jawaban Anda telah otomatis dikumpulkan dan dinilai.'
            : 'Tes Kemampuan Akademik selesai dinilai!',
      );
      context.go('/student/results');
    } catch (e) {
      if (!mounted) return;
      showAppSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String _formatClock(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const LoadingView(message: 'Memuat Tes Kemampuan Akademik...');
    if (_error != null) return ErrorStateView(message: _error!, onRetry: _loadAssessment);
    if (_assessment == null) {
      return const EmptyStateView(
        icon: Icons.calculate_outlined,
        title: 'Tes Akademik Belum Tersedia',
        description: 'Belum ada instrumen Tes Kemampuan Akademik aktif di sistem.',
      );
    }

    if (_attempt == null) return _buildIntroView();
    return _buildExamView();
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
                    StatusBadge.neutral('${_assessment!['questions_count'] ?? 0} Soal Pilihan Ganda'),
                    if (_assessment!['duration_minutes'] != null)
                      StatusBadge.warning('${_assessment!['duration_minutes']} Menit', icon: Icons.timer_outlined),
                    StatusBadge.success('Penilaian Server-Side', icon: Icons.verified_outlined),
                  ],
                ),
                const SizedBox(height: 16),
                Text(_assessment!['title']?.toString() ?? 'Tes Kemampuan Akademik', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text(
                  _assessment!['description']?.toString() ?? '',
                  style: const TextStyle(color: MajorFitColors.textSecondary, height: 1.55),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: MajorFitColors.blueLight, borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.assignment_outlined, color: MajorFitColors.blue),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Aturan & Petunjuk Tes', style: TextStyle(fontWeight: FontWeight.w700, color: MajorFitColors.navy)),
                            const SizedBox(height: 4),
                            Text(_assessment!['instructions']?.toString() ?? '', style: const TextStyle(fontSize: 13.5)),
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
                    decoration: BoxDecoration(color: MajorFitColors.warningSoft, borderRadius: BorderRadius.circular(10)),
                    child: Text(
                      'Sesi tes yang sedang berjalan ditemukan (${inProgress['answered_count']} soal tersimpan). Klik Lanjutkan untuk meneruskan pengerjaan.',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
                if (latestResult != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Skor tes terakhir: ${asDouble(latestResult['overall_score']).toStringAsFixed(1)} / 100 (${formatIsoDate(latestResult['calculated_at']?.toString(), withTime: true)}).',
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
                      icon: Icon(inProgress != null ? Icons.play_arrow_rounded : Icons.calculate_rounded, size: 18),
                      label: Text(inProgress != null ? 'Lanjutkan Tes Akademik' : 'Mulai Tes Kemampuan Akademik'),
                    ),
                    if (inProgress != null)
                      OutlinedButton.icon(
                        onPressed: () => _startOrResume(forceNew: true),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Mulai Percobaan Baru'),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: '4 Kategori Kemampuan Akademik'),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (ctx, c) {
              final cols = c.maxWidth >= 820 ? 4 : (c.maxWidth >= 500 ? 2 : 1);
              final w = (c.maxWidth - (cols - 1) * 12) / cols;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: domains.map((d) {
                  final code = d['code']?.toString() ?? '';
                  final color = MajorFitColors.academicColors[code] ?? MajorFitColors.blue;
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
                          StatusBadge(label: d['name']?.toString() ?? code, color: color),
                          const SizedBox(height: 8),
                          Text(d['description']?.toString() ?? '', style: const TextStyle(fontSize: 12.5, color: MajorFitColors.textSecondary)),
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

  Widget _buildExamView() {
    if (_questions.isEmpty) {
      return const EmptyStateView(icon: Icons.quiz_outlined, title: 'Soal Kosong', description: 'Belum ada soal aktif pada tes ini.');
    }

    final question = _questions[_currentIndex];
    final qId = asInt(question['id']);
    final domain = question['domain'] as Map<String, dynamic>? ?? {};
    final options = (question['options'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final selectedOptId = _selectedOptions[qId];
    final isWide = MediaQuery.of(context).size.width >= 960;
    final lowTime = _remainingSeconds > 0 && _remainingSeconds <= 180;

    final questionPanel = Container(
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
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              Wrap(
                spacing: 8,
                children: [
                  StatusBadge.info('Soal ${_currentIndex + 1} / ${_questions.length}'),
                  StatusBadge(
                    label: domain['name']?.toString() ?? domain['code']?.toString() ?? 'Akademik',
                    color: MajorFitColors.academicColors[domain['code']?.toString()] ?? MajorFitColors.navy,
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_remainingSeconds > 0) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: lowTime ? MajorFitColors.errorSoft : MajorFitColors.navy,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.timer_outlined, size: 16, color: lowTime ? MajorFitColors.error : Colors.white),
                          const SizedBox(width: 6),
                          Text(
                            _formatClock(_remainingSeconds),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: lowTime ? MajorFitColors.error : Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Text(
                    _saving ? 'Menyimpan...' : 'Tersimpan',
                    style: TextStyle(fontSize: 12, color: _saving ? MajorFitColors.textMuted : MajorFitColors.success),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: _selectedOptions.length / _questions.length,
              minHeight: 6,
              backgroundColor: MajorFitColors.surfaceAlt,
              valueColor: const AlwaysStoppedAnimation<Color>(MajorFitColors.blue),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            question['question_text']?.toString() ?? '',
            style: const TextStyle(fontSize: 17.5, fontWeight: FontWeight.w600, height: 1.55, color: MajorFitColors.textPrimary),
          ),
          const SizedBox(height: 22),
          ...options.map((opt) {
            final optId = asInt(opt['id']);
            final isSelected = selectedOptId == optId;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _selectOption(qId, optId),
                child: Container(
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
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: isSelected ? MajorFitColors.blue : MajorFitColors.borderStrong),
                        ),
                        child: Text(
                          opt['option_label']?.toString() ?? '',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: isSelected ? Colors.white : MajorFitColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          opt['option_text']?.toString() ?? '',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                            color: MajorFitColors.textPrimary,
                          ),
                        ),
                      ),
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
                  label: const Text('Soal Berikutnya'),
                )
              else
                ElevatedButton.icon(
                  onPressed: _submitting ? null : () => _submitAttempt(),
                  icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                  label: const Text('Kumpulkan & Nilai'),
                ),
            ],
          ),
        ],
      ),
    );

    final navPanel = Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: MajorFitColors.surface,
        borderRadius: BorderRadius.circular(MajorFitTheme.radiusMd),
        border: Border.all(color: MajorFitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Peta Soal', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
          const SizedBox(height: 6),
          Text('${_selectedOptions.length} dari ${_questions.length} soal dijawab', style: const TextStyle(fontSize: 12, color: MajorFitColors.textMuted)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(_questions.length, (i) {
              final id = asInt(_questions[i]['id']);
              final answered = _selectedOptions.containsKey(id);
              final current = i == _currentIndex;
              return InkWell(
                onTap: () => setState(() => _currentIndex = i),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: 40,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: current
                        ? MajorFitColors.navy
                        : answered
                            ? MajorFitColors.successSoft
                            : MajorFitColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: current
                          ? MajorFitColors.navy
                          : answered
                              ? MajorFitColors.success
                              : MajorFitColors.border,
                    ),
                  ),
                  child: Text(
                    '${i + 1}',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                      color: current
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
            onPressed: _submitting ? null : () => _submitAttempt(),
            icon: _submitting
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.task_alt_rounded, size: 18),
            label: const Text('Selesaikan Tes'),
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
                Expanded(flex: 7, child: questionPanel),
                const SizedBox(width: 20),
                Expanded(flex: 3, child: navPanel),
              ],
            )
          : Column(
              children: [
                questionPanel,
                const SizedBox(height: 16),
                navPanel,
              ],
            ),
    );
  }
}
