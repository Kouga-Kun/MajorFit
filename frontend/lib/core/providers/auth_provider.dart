import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/network/api_client.dart';
import '../models/user_model.dart';

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient();
});

class AuthState {
  final bool isInitialized;
  final bool isLoading;
  final UserModel? user;
  final String? token;
  final String? errorMessage;

  const AuthState({
    this.isInitialized = false,
    this.isLoading = false,
    this.user,
    this.token,
    this.errorMessage,
  });

  bool get isAuthenticated => user != null && token != null && token!.isNotEmpty;
  bool get isStudent => user?.isStudent ?? false;
  bool get isAdmin => user?.isAdmin ?? false;

  String get homeRoute => isAdmin ? '/admin/dashboard' : '/student/dashboard';

  AuthState copyWith({
    bool? isInitialized,
    bool? isLoading,
    UserModel? user,
    bool clearUser = false,
    String? token,
    bool clearToken = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      isInitialized: isInitialized ?? this.isInitialized,
      isLoading: isLoading ?? this.isLoading,
      user: clearUser ? null : (user ?? this.user),
      token: clearToken ? null : (token ?? this.token),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  static const _tokenKey = 'majorfit_auth_token';
  final ApiClient _api;

  AuthNotifier(this._api) : super(const AuthState()) {
    _api.onUnauthorized = () {
      _clearSessionLocal();
    };
    bootstrap();
  }

  Future<void> bootstrap() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedToken = prefs.getString(_tokenKey);
      if (savedToken == null || savedToken.isEmpty) {
        state = state.copyWith(isInitialized: true, clearUser: true, clearToken: true);
        return;
      }

      _api.setToken(savedToken);
      final res = await _api.get('/auth/me');
      final userJson = (res['data'] as Map<String, dynamic>)['user'] as Map<String, dynamic>;
      state = AuthState(
        isInitialized: true,
        isLoading: false,
        user: UserModel.fromJson(userJson),
        token: savedToken,
      );
    } catch (_) {
      await _clearSessionLocal();
    }
  }

  Future<UserModel> login({required String email, required String password}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final res = await _api.post('/auth/login', data: {
        'email': email.trim(),
        'password': password,
      });

      final data = res['data'] as Map<String, dynamic>;
      final token = data['token'].toString();
      final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);

      _api.setToken(token);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, token);

      state = AuthState(
        isInitialized: true,
        isLoading: false,
        user: user,
        token: token,
      );
      return user;
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      rethrow;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      rethrow;
    }
  }

  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    required String educationLevel,
    required String gradeLevel,
    required String schoolName,
    String? majorTrack,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final res = await _api.post('/auth/register', data: {
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
        'password_confirmation': passwordConfirmation,
        'education_level': educationLevel,
        'grade_level': gradeLevel,
        'school_name': schoolName.trim(),
        'major_track': majorTrack?.trim(),
      });

      final data = res['data'] as Map<String, dynamic>;
      final token = data['token'].toString();
      final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);

      _api.setToken(token);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, token);

      state = AuthState(
        isInitialized: true,
        isLoading: false,
        user: user,
        token: token,
      );
      return user;
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      rethrow;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      rethrow;
    }
  }

  Future<void> refreshUser() async {
    if (!state.isAuthenticated) return;
    try {
      final res = await _api.get('/auth/me');
      final userJson = (res['data'] as Map<String, dynamic>)['user'] as Map<String, dynamic>;
      state = state.copyWith(user: UserModel.fromJson(userJson));
    } catch (_) {
      // Keep current session unless 401 triggers interceptor
    }
  }

  Future<void> logout() async {
    try {
      if (state.token != null) {
        await _api.post('/auth/logout');
      }
    } catch (_) {
      // Always clear local session even if server call fails
    } finally {
      await _clearSessionLocal();
    }
  }

  Future<void> _clearSessionLocal() async {
    _api.setToken(null);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_tokenKey);
    } catch (_) {}
    state = const AuthState(isInitialized: true, isLoading: false);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.watch(apiClientProvider));
});
