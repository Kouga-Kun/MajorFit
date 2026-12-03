import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/majorfit_theme.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/widgets/common_widgets.dart';

class ResetPasswordPage extends ConsumerStatefulWidget {
  final String? initialEmail;
  final String? initialToken;

  const ResetPasswordPage({super.key, this.initialEmail, this.initialToken});

  @override
  ConsumerState<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends ConsumerState<ResetPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailCtrl;
  late final TextEditingController _tokenCtrl;
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _emailCtrl = TextEditingController(text: widget.initialEmail ?? '');
    _tokenCtrl = TextEditingController(text: widget.initialToken ?? '');
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _tokenCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = ref.read(apiClientProvider);
      await api.post('/auth/reset-password', data: {
        'email': _emailCtrl.text.trim(),
        'token': _tokenCtrl.text.trim(),
        'password': _passCtrl.text,
        'password_confirmation': _confirmCtrl.text,
      });
      if (!mounted) return;
      showAppSnack(context, 'Kata sandi berhasil diperbarui. Silakan login.');
      context.go('/login');
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MajorFitColors.background,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: MajorFitLogo(showSubtitle: true)),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(26),
                  decoration: BoxDecoration(
                    color: MajorFitColors.surface,
                    borderRadius: BorderRadius.circular(MajorFitTheme.radiusLg),
                    border: Border.all(color: MajorFitColors.border),
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Reset Kata Sandi', style: Theme.of(context).textTheme.headlineSmall),
                        const SizedBox(height: 6),
                        const Text(
                          'Masukkan email, token pemulihan, dan kata sandi baru Anda.',
                          style: TextStyle(color: MajorFitColors.textSecondary, fontSize: 13.5),
                        ),
                        const SizedBox(height: 18),
                        if (_error != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(color: MajorFitColors.errorSoft, borderRadius: BorderRadius.circular(8)),
                            child: Text(_error!, style: const TextStyle(color: Color(0xFF991B1B), fontSize: 13)),
                          ),
                          const SizedBox(height: 14),
                        ],
                        TextFormField(
                          controller: _emailCtrl,
                          decoration: const InputDecoration(labelText: 'Email'),
                          validator: (v) => (v == null || !v.contains('@')) ? 'Email tidak valid.' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _tokenCtrl,
                          decoration: const InputDecoration(labelText: 'Token Reset'),
                          validator: (v) => (v == null || v.trim().isEmpty) ? 'Token wajib diisi.' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _passCtrl,
                          obscureText: true,
                          decoration: const InputDecoration(labelText: 'Kata Sandi Baru (min. 8 karakter)'),
                          validator: (v) => (v == null || v.length < 8) ? 'Minimal 8 karakter.' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _confirmCtrl,
                          obscureText: true,
                          decoration: const InputDecoration(labelText: 'Konfirmasi Kata Sandi Baru'),
                          validator: (v) => v != _passCtrl.text ? 'Konfirmasi tidak cocok.' : null,
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          height: 44,
                          child: ElevatedButton(
                            onPressed: _loading ? null : _submit,
                            child: _loading
                                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : const Text('Simpan Kata Sandi Baru'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () => context.go('/login'),
                          child: const Text('Kembali ke Login'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
