import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_apt/core/config/api_config.dart';
import 'package:flutter_apt/core/network/api_exception.dart';
import 'package:flutter_apt/core/network/providers.dart';
import 'package:flutter_apt/features/auth/data/auth_api.dart';
import 'package:flutter_apt/features/auth/domain/user_model.dart';

enum AuthStatus {
  checking,
  authenticated,
  unauthenticated,
}

class AuthState {
  final AuthStatus status;
  final UserModel? user;
  final bool isSubmitting;
  final String? notice;

  const AuthState({
    required this.status,
    this.user,
    this.isSubmitting = false,
    this.notice,
  });

  const AuthState.checking() : this(status: AuthStatus.checking);

  const AuthState.authenticated(UserModel user)
      : this(status: AuthStatus.authenticated, user: user);

  const AuthState.unauthenticated({String? notice, bool isSubmitting = false})
      : this(
          status: AuthStatus.unauthenticated,
          notice: notice,
          isSubmitting: isSubmitting,
        );

  AuthState copyWith({
    AuthStatus? status,
    UserModel? user,
    bool? isSubmitting,
    String? notice,
    bool clearNotice = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      notice: clearNotice ? null : (notice ?? this.notice),
    );
  }
}

final authApiProvider = Provider<AuthApi>((ref) {
  return AuthApi(ref.watch(apiClientProvider));
});

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    final client = ref.read(apiClientProvider);
    client.setUnauthorizedCallback(_handleUnauthorized);
    Future.microtask(_restoreSession);
    return const AuthState.checking();
  }

  Future<void> _restoreSession() async {
    final storage = ref.read(tokenStorageProvider);
    final client = ref.read(apiClientProvider);

    final savedUrl = await storage.getBaseUrl();
    if (savedUrl != null && savedUrl.trim().isNotEmpty) {
      client.setBaseUrl(ApiConfig.normalizeBaseUrl(savedUrl));
    }

    final token = await storage.getToken(expectedServerUrl: client.baseUrl);
    if (token == null || token.isEmpty) {
      await storage.deleteToken();
      state = const AuthState.unauthenticated();
      return;
    }

    try {
      final user = await ref.read(authApiProvider).fetchMe();
      if (!user.isResident) {
        await storage.deleteToken();
        state = const AuthState.unauthenticated(
          notice: 'Ứng dụng này chỉ dành cho tài khoản Cư dân.',
        );
        return;
      }
      state = AuthState.authenticated(user);
    } on ApiException {
      await storage.deleteToken();
      state = const AuthState.unauthenticated();
    } catch (_) {
      state = const AuthState.unauthenticated();
    }
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isSubmitting: true, clearNotice: true);
    final storage = ref.read(tokenStorageProvider);
    final authApi = ref.read(authApiProvider);

    try {
      final result = await authApi.login(email: email, password: password);
      if (!result.user.isResident) {
        state = const AuthState.unauthenticated(isSubmitting: false);
        throw ApiException(
          'Tài khoản "${result.user.vaiTroLabel}" không thể dùng ứng dụng Cư dân. '
          'Vui lòng đăng nhập bằng tài khoản Cư dân (CU_DAN).',
        );
      }

      final activeServerUrl = ref.read(apiClientProvider).baseUrl;
      await storage.saveToken(result.token, serverUrl: activeServerUrl);

      UserModel fullUser = result.user;
      try {
        fullUser = await authApi.fetchMe();
      } catch (_) {
        // Fallback to user payload returned from login if /api/me temporarily fails.
      }

      state = AuthState.authenticated(fullUser);
    } catch (e) {
      state = const AuthState.unauthenticated(isSubmitting: false);
      rethrow;
    }
  }

  Future<void> refreshProfile() async {
    if (state.status != AuthStatus.authenticated) return;
    final user = await ref.read(authApiProvider).fetchMe();
    state = AuthState.authenticated(user);
  }

  Future<void> logout({String? notice}) async {
    final storage = ref.read(tokenStorageProvider);
    await storage.deleteToken();
    state = AuthState.unauthenticated(notice: notice);
  }

  Future<void> _handleUnauthorized() async {
    if (state.status == AuthStatus.authenticated) {
      state = const AuthState.unauthenticated(
        notice: 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
      );
    }
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
