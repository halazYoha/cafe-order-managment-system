import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/network/api_exception.dart';
import '../core/storage/secure_storage.dart';
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';

// ── Session state ──────────────────────────────────────────────────────────

class SessionState {
  const SessionState({
    this.user,
    this.role,
    this.isLoading = false,
    this.error,
  });

  final UserModel? user;
  final String? role;
  final bool isLoading;
  final String? error;

  bool get isAuthenticated => user != null;

  SessionState copyWith({
    UserModel? user,
    String? role,
    bool? isLoading,
    String? error,
    bool clearError = false,
    bool clearUser = false,
  }) {
    return SessionState(
      user: clearUser ? null : (user ?? this.user),
      role: role ?? this.role,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

// ── Controller ─────────────────────────────────────────────────────────────

class AuthController extends StateNotifier<SessionState> {
  AuthController() : super(const SessionState()) {
    _restoreSession();
  }

  final _repo = AuthRepository();

  Future<void> _restoreSession() async {
    state = state.copyWith(isLoading: true);
    try {
      final hasToken = await SecureStorage.hasToken();
      if (!hasToken) {
        state = state.copyWith(isLoading: false);
        return;
      }
      final role = await SecureStorage.getRole();
      final user = await _repo.getMe();
      state = SessionState(user: user, role: role, isLoading: false);
    } catch (_) {
      await SecureStorage.clearAll();
      state = const SessionState(isLoading: false);
    }
  }

  Future<void> login(String username, String password) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final result = await _repo.login(username, password);
      await SecureStorage.saveSession(
        token: result.token,
        role: result.role,
        userId: result.userId,
        username: result.username,
        fullName: result.fullName,
      );
      final user = await _repo.getMe();
      state = SessionState(user: user, role: result.role, isLoading: false);
    } catch (e) {
      final ex = ApiException.from(e);
      // Map status codes to clear user-facing messages
      final message = switch (ex.statusCode) {
        401 => 'Incorrect username or password.',
        403 => 'Your account has been deactivated. Contact an admin.',
        404 => 'Username not found.',
        null => ex.message, // network error — message is already human-readable
        _   => ex.message,
      };
      state = state.copyWith(isLoading: false, error: message);
    }
  }

  Future<void> logout() async {
    await SecureStorage.clearAll();
    state = const SessionState();
  }

  void clearError() => state = state.copyWith(clearError: true);
}

// ── Providers ──────────────────────────────────────────────────────────────

final authControllerProvider =
    StateNotifierProvider<AuthController, SessionState>(
  (ref) => AuthController(),
);

final currentRoleProvider = Provider<String?>((ref) {
  return ref.watch(authControllerProvider).role;
});

final authLoadingProvider = Provider<bool>((ref) {
  return ref.watch(authControllerProvider).isLoading;
});
