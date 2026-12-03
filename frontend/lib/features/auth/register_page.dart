import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/majorfit_theme.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/widgets/common_widgets.dart';

class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _schoolCtrl = TextEditingController();
  final _trackCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  String _educationLevel = 'SMA';
  String _gradeLevel = '12';
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _schoolCtrl.dispose();
    _trackCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _error = null);
    try {
      await ref.read(authProvider.notifier).register(
            name: _nameCtrl.text,
            email: _emailCtrl.text,
            password: _passCtrl.text,
            passwordConfirmation: _confirmCtrl.text,
            educationLevel: _educationLevel,
            gradeLevel: _gradeLevel,
            schoolName: _schoolCtrl.text,
            majorTrack: _trackCtrl.text.trim().isEmpty ? null : _trackCtrl.text.trim(),
          );
      if (!mounted) return;
      context.go('/student/dashboard');
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: MajorFitColors.background,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: MajorFitLogo(showSubtitle: true, iconSize: 40)),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: MajorFitColors.surface,
                    borderRadius: BorderRadius.circular(MajorFitTheme.radiusLg),
                    border: Border.all(color: MajorFitColors.border),
                    boxShadow: MajorFitTheme.subtleShadow,
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Daftar Akun Siswa', style: Theme.of(context).textTheme.headlineSmall),
                        const SizedBox(height: 4),
                        const Text(
                          'Mulai perjalanan eksplorasi minat, kemampuan akademik, dan jurusan impianmu.',
                          style: TextStyle(color: MajorFitColors.textSecondary, fontSize: 13.5),
                        ),
                        const SizedBox(height: 20),
                        if (_error != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: MajorFitColors.errorSoft,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(_error!, style: const TextStyle(color: Color(0xFF991B1B), fontSize: 13)),
                          ),
                          const SizedBox(height: 16),
                        ],
                        TextFormField(
                          controller: _nameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Nama Lengkap',
                            prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
                          ),
                          validator: (v) => (v == null || v.trim().length < 2) ? 'Nama lengkap minimal 2 karakter.' : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Email Aktif',
                            prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return 'Email wajib diisi.';
                            if (!v.contains('@')) return 'Format email tidak valid.';
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _educationLevel,
                                isExpanded: true,
                                decoration: const InputDecoration(labelText: 'Jenjang'),
                                items: const [
                                  DropdownMenuItem(value: 'SMA', child: Text('SMA')),
                                  DropdownMenuItem(value: 'SMK', child: Text('SMK')),
                                ],
                                onChanged: (v) => setState(() => _educationLevel = v ?? 'SMA'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _gradeLevel,
                                isExpanded: true,
                                decoration: const InputDecoration(labelText: 'Kelas'),
                                items: const [
                                  DropdownMenuItem(value: '10', child: Text('Kelas 10')),
                                  DropdownMenuItem(value: '11', child: Text('Kelas 11')),
                                  DropdownMenuItem(value: '12', child: Text('Kelas 12')),
                                ],
                                onChanged: (v) => setState(() => _gradeLevel = v ?? '12'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _schoolCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Asal Sekolah',
                            hintText: 'Contoh: SMA Negeri 8 Jakarta',
                            prefixIcon: Icon(Icons.account_balance_outlined, size: 20),
                          ),
                          validator: (v) => (v == null || v.trim().length < 3) ? 'Nama sekolah wajib diisi.' : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _trackCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Peminatan / Kompetensi Keahlian (Opsional)',
                            hintText: 'Contoh: MIPA, IPS, RPL, TKJ, AKL',
                            prefixIcon: Icon(Icons.bookmark_outline_rounded, size: 20),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _passCtrl,
                          obscureText: _obscure,
                          decoration: InputDecoration(
                            labelText: 'Kata Sandi (min. 8 karakter)',
                            prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                            suffixIcon: IconButton(
                              onPressed: () => setState(() => _obscure = !_obscure),
                              icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                            ),
                          ),
                          validator: (v) => (v == null || v.length < 8) ? 'Kata sandi minimal 8 karakter.' : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _confirmCtrl,
                          obscureText: _obscure,
                          decoration: const InputDecoration(
                            labelText: 'Konfirmasi Kata Sandi',
                            prefixIcon: Icon(Icons.lock_reset_rounded, size: 20),
                          ),
                          validator: (v) => v != _passCtrl.text ? 'Konfirmasi kata sandi tidak cocok.' : null,
                        ),
                        const SizedBox(height: 22),
                        SizedBox(
                          height: 46,
                          child: ElevatedButton(
                            onPressed: auth.isLoading ? null : _submit,
                            child: auth.isLoading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : const Text('Buat Akun Siswa'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text('Sudah memiliki akun?', style: TextStyle(color: MajorFitColors.textSecondary)),
                    TextButton(
                      onPressed: () => context.go('/login'),
                      child: const Text('Masuk di sini', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
