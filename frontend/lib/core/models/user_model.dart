class StudentProfileModel {
  final String? educationLevel;
  final String? schoolName;
  final String? gradeLevel;
  final String? majorTrack;
  final String? phone;
  final String? city;
  final String? province;
  final String? birthDate;
  final int? targetGraduationYear;
  final String? bio;

  const StudentProfileModel({
    this.educationLevel,
    this.schoolName,
    this.gradeLevel,
    this.majorTrack,
    this.phone,
    this.city,
    this.province,
    this.birthDate,
    this.targetGraduationYear,
    this.bio,
  });

  factory StudentProfileModel.fromJson(Map<String, dynamic> json) {
    return StudentProfileModel(
      educationLevel: json['education_level']?.toString(),
      schoolName: json['school_name']?.toString(),
      gradeLevel: json['grade_level']?.toString(),
      majorTrack: json['major_track']?.toString(),
      phone: json['phone']?.toString(),
      city: json['city']?.toString(),
      province: json['province']?.toString(),
      birthDate: json['birth_date']?.toString(),
      targetGraduationYear: json['target_graduation_year'] is int
          ? json['target_graduation_year'] as int
          : int.tryParse(json['target_graduation_year']?.toString() ?? ''),
      bio: json['bio']?.toString(),
    );
  }

  String get educationSummary {
    final parts = <String>[];
    if (educationLevel != null && educationLevel!.isNotEmpty) {
      parts.add(educationLevel!);
    }
    if (gradeLevel != null && gradeLevel!.isNotEmpty) {
      parts.add('Kelas $gradeLevel');
    }
    if (majorTrack != null && majorTrack!.isNotEmpty) {
      parts.add(majorTrack!);
    }
    return parts.isEmpty ? 'Siswa SMA/SMK' : parts.join(' • ');
  }
}

class UserModel {
  final int id;
  final String name;
  final String email;
  final String role;
  final String status;
  final String? avatarUrl;
  final String? lastLoginAt;
  final String? createdAt;
  final StudentProfileModel? studentProfile;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.status,
    this.avatarUrl,
    this.lastLoginAt,
    this.createdAt,
    this.studentProfile,
  });

  bool get isAdmin => role == 'admin';
  bool get isStudent => role == 'student';

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'MF';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['id'] as num).toInt(),
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      role: json['role']?.toString() ?? 'student',
      status: json['status']?.toString() ?? 'active',
      avatarUrl: json['avatar_url']?.toString(),
      lastLoginAt: json['last_login_at']?.toString(),
      createdAt: json['created_at']?.toString(),
      studentProfile: json['student_profile'] is Map<String, dynamic>
          ? StudentProfileModel.fromJson(json['student_profile'] as Map<String, dynamic>)
          : null,
    );
  }
}
