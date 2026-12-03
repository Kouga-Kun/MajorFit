import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/majorfit_theme.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/widgets/common_widgets.dart';

class StudentProfilePage extends ConsumerStatefulWidget {
  const StudentProfilePage({super.key});

  @override
  ConsumerState<StudentProfilePage> createState() => _StudentProfilePageState();
}

class _StudentProfilePageState extends ConsumerState<StudentProfilePage> {
  final _profileFormKey = GlobalKey<FormState>();
  final _passwordFormKey = GlobalKey<FormState>();

  final _nameCtrl = TextEditingController();
  final _schoolCtrl = TextEditingController();
  final _trackCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _provinceCtrl = TextEditingController();
  final _gradYearCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();

  final _currentPassCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();

  String _educationLevel = 'SMA';
  String _gradeLevel = '12';
  bool _loading = true;
  bool _savingProfile = false;
  bool _savingPassword = false;
  bool _uploadingAvatar = false;
  String? _avatarUrl;
  String _email = '';
  String? _createdAt;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _schoolCtrl.dispose();
    _trackCtrl.dispose();
    _phoneCtrl.dispose();
    _cityCtrl.dispose();
    _provinceCtrl.dispose();
    _gradYearCtrl.dispose();
    _bioCtrl.dispose();
    _currentPassCtrl.dispose();
    _newPassCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() => _loading = true);
    try {
      final res = await ref.read(apiClientProvider).get('/profile');
      final data = res['data'] as Map<String, dynamic>? ?? {};
      final sp = data['student_profile'] as Map<String, dynamic>? ?? {};

      _nameCtrl.text = data['name']?.toString() ?? '';
      _email = data['email']?.toString() ?? '';
      _avatarUrl = data['avatar_url']?.toString();
      _createdAt = data['created_at']?.toString();

      _educationLevel = sp['education_level']?.toString() ?? 'SMA';
      _gradeLevel = sp['grade_level']?.toString() ?? '12';
      _schoolCtrl.text = sp['school_name']?.toString() ?? '';
      _trackCtrl.text = sp['major_track']?.toString() ?? '';
      _phoneCtrl.text = sp['phone']?.toString() ?? '';
      _cityCtrl.text = sp['city']?.toString() ?? '';
      _provinceCtrl.text = sp['province']?.toString() ?? '';
      _gradYearCtrl.text = sp['target_graduation_year']?.toString() ?? '';
      _bioCtrl.text = sp['bio']?.toString() ?? '';
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveProfile() async {
    if (!_profileFormKey.currentState!.validate()) return;
    setState(() => _savingProfile = true);
    try {
      await ref.read(apiClientProvider).put('/profile', data: {
        'name': _nameCtrl.text.trim(),
        'education_level': _educationLevel,
        'grade_level': _gradeLevel,
        'school_name': _schoolCtrl.text.trim(),
        'major_track': _trackCtrl.text.trim().isEmpty ? null : _trackCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
        'city': _cityCtrl.text.trim().isEmpty ? null : _cityCtrl.text.trim(),
        'province': _provinceCtrl.text.trim().isEmpty ? null : _provinceCtrl.text.trim(),
        'target_graduation_year': int.tryParse(_gradYearCtrl.text.trim()),
        'bio': _bioCtrl.text.trim().isEmpty ? null : _bioCtrl.text.trim(),
      });
      await ref.read(authProvider.notifier).refreshUser();
      if (mounted) showAppSnack(context, 'Profil siswa berhasil diperbarui.');
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _savingProfile = false);
    }
  }

  Future<void> _pickAndUploadAvatar() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    if (file.bytes == null) return;

    setState(() => _uploadingAvatar = true);
    try {
      final formData = FormData.fromMap({
        'avatar': MultipartFile.fromBytes(file.bytes!, filename: file.name),
      });
      final res = await ref.read(apiClientProvider).post(
        '/profile/avatar',
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );
      final data = res['data'] as Map<String, dynamic>?;
      setState(() => _avatarUrl = data?['avatar_url']?.toString());
      await ref.read(authProvider.notifier).refreshUser();
      if (mounted) showAppSnack(context, 'Foto profil berhasil diunggah.');
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _uploadingAvatar = false);
    }
  }

  Future<void> _changePassword() async {
    if (!_passwordFormKey.currentState!.validate()) return;
    setState(() => _savingPassword = true);
    try {
      await ref.read(apiClientProvider).put('/profile/password', data: {
        'current_password': _currentPassCtrl.text,
        'password': _newPassCtrl.text,
        'password_confirmation': _confirmPassCtrl.text,
      });
      _currentPassCtrl.clear();
      _newPassCtrl.clear();
      _confirmPassCtrl.clear();
      if (mounted) showAppSnack(context, 'Kata sandi berhasil diubah.');
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _savingPassword = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const LoadingView(message: 'Memuat profil siswa...');
    final user = ref.watch(authProvider).user;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Avatar & Account Card
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: MajorFitColors.surface,
              borderRadius: BorderRadius.circular(MajorFitTheme.radiusMd),
              border: Border.all(color: MajorFitColors.border),
            ),
            child: Wrap(
              spacing: 20,
              runSpacing: 16,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                CircleAvatar(
                  radius: 38,
                  backgroundColor: MajorFitColors.navy,
                  backgroundImage: _avatarUrl != null ? NetworkImage(_avatarUrl!) : null,
                  child: _avatarUrl == null
                      ? Text(
                          user?.initials ?? 'MF',
                          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
                        )
                      : null,
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_nameCtrl.text, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                    Text(_email, style: const TextStyle(color: MajorFitColors.textSecondary)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: [
                        StatusBadge.info('Akun Siswa'),
                        StatusBadge.success('Aktif'),
                        if (_createdAt != null) StatusBadge.neutral('Bergabung ${formatIsoDate(_createdAt)}'),
                      ],
                    ),
                  ],
                ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  onPressed: _uploadingAvatar ? null : _pickAndUploadAvatar,
                  icon: _uploadingAvatar
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.photo_camera_outlined, size: 18),
                  label: const Text('Ubah Foto Profil'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Edit Profile Form
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: MajorFitColors.surface,
              borderRadius: BorderRadius.circular(MajorFitTheme.radiusMd),
              border: Border.all(color: MajorFitColors.border),
            ),
            child: Form(
              key: _profileFormKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader(title: 'Informasi Pendidikan & Pribadi'),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 16,
                    runSpacing: 14,
                    children: [
                      SizedBox(
                        width: 340,
                        child: TextFormField(
                          controller: _nameCtrl,
                          decoration: const InputDecoration(labelText: 'Nama Lengkap *'),
                          validator: (v) => (v == null || v.trim().length < 2) ? 'Nama wajib diisi.' : null,
                        ),
                      ),
                      SizedBox(
                        width: 160,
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
                      SizedBox(
                        width: 160,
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
                      SizedBox(
                        width: 340,
                        child: TextFormField(
                          controller: _schoolCtrl,
                          decoration: const InputDecoration(labelText: 'Asal Sekolah'),
                        ),
                      ),
                      SizedBox(
                        width: 340,
                        child: TextFormField(
                          controller: _trackCtrl,
                          decoration: const InputDecoration(labelText: 'Peminatan / Jurusan Sekolah'),
                        ),
                      ),
                      SizedBox(
                        width: 240,
                        child: TextFormField(
                          controller: _phoneCtrl,
                          decoration: const InputDecoration(labelText: 'No. Telepon'),
                        ),
                      ),
                      SizedBox(
                        width: 220,
                        child: TextFormField(
                          controller: _cityCtrl,
                          decoration: const InputDecoration(labelText: 'Kota / Kabupaten'),
                        ),
                      ),
                      SizedBox(
                        width: 220,
                        child: TextFormField(
                          controller: _provinceCtrl,
                          decoration: const InputDecoration(labelText: 'Provinsi'),
                        ),
                      ),
                      SizedBox(
                        width: 200,
                        child: TextFormField(
                          controller: _gradYearCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Target Tahun Lulus'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _bioCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Tentang Saya & Minat Belajar'),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton.icon(
                    onPressed: _savingProfile ? null : _saveProfile,
                    icon: _savingProfile
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.save_outlined, size: 18),
                    label: const Text('Simpan Perubahan Profil'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Change Password Form
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: MajorFitColors.surface,
              borderRadius: BorderRadius.circular(MajorFitTheme.radiusMd),
              border: Border.all(color: MajorFitColors.border),
            ),
            child: Form(
              key: _passwordFormKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader(title: 'Keamanan & Ubah Kata Sandi'),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 14,
                    runSpacing: 14,
                    children: [
                      SizedBox(
                        width: 280,
                        child: TextFormField(
                          controller: _currentPassCtrl,
                          obscureText: true,
                          decoration: const InputDecoration(labelText: 'Kata Sandi Saat Ini'),
                          validator: (v) => (v == null || v.isEmpty) ? 'Wajib diisi.' : null,
                        ),
                      ),
                      SizedBox(
                        width: 280,
                        child: TextFormField(
                          controller: _newPassCtrl,
                          obscureText: true,
                          decoration: const InputDecoration(labelText: 'Kata Sandi Baru (min. 8 karakter)'),
                          validator: (v) => (v == null || v.length < 8) ? 'Minimal 8 karakter.' : null,
                        ),
                      ),
                      SizedBox(
                        width: 280,
                        child: TextFormField(
                          controller: _confirmPassCtrl,
                          obscureText: true,
                          decoration: const InputDecoration(labelText: 'Konfirmasi Kata Sandi Baru'),
                          validator: (v) => v != _newPassCtrl.text ? 'Konfirmasi tidak cocok.' : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: _savingPassword ? null : _changePassword,
                    icon: const Icon(Icons.lock_reset_rounded, size: 18),
                    label: const Text('Perbarui Kata Sandi'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
