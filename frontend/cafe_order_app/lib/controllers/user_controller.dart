import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/network/api_exception.dart';
import '../models/user_model.dart';
import '../repositories/user_repository.dart';

class UserState {
  const UserState({
    this.users = const [],
    this.isLoading = false,
    this.error,
  });

  final List<UserModel> users;
  final bool isLoading;
  final String? error;

  UserState copyWith({
    List<UserModel>? users,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return UserState(
      users: users ?? this.users,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class UserController extends StateNotifier<UserState> {
  UserController() : super(const UserState());

  final _repo = UserRepository();

  Future<void> loadAll({String? role}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final users = await _repo.getAll(role: role);
      state = state.copyWith(users: users, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _msg(e));
    }
  }

  Future<bool> create({
    required String fullName,
    required String username,
    required String password,
    required String role,
  }) async {
    try {
      final user = await _repo.create(
        fullName: fullName,
        username: username,
        password: password,
        role: role,
      );
      state = state.copyWith(users: [...state.users, user]);
      return true;
    } catch (e) {
      state = state.copyWith(error: _msg(e));
      return false;
    }
  }

  Future<bool> update({
    required int id,
    required String fullName,
    required String username,
    required String role,
    required bool active,
  }) async {
    try {
      final updated = await _repo.update(
        id: id,
        fullName: fullName,
        username: username,
        role: role,
        active: active,
      );
      state = state.copyWith(
        users: state.users.map((u) => u.id == id ? updated : u).toList(),
      );
      return true;
    } catch (e) {
      state = state.copyWith(error: _msg(e));
      return false;
    }
  }

  Future<bool> resetPassword(int id, String newPassword) async {
    try {
      await _repo.resetPassword(id, newPassword);
      return true;
    } catch (e) {
      state = state.copyWith(error: _msg(e));
      return false;
    }
  }

  Future<bool> delete(int id) async {
    try {
      await _repo.delete(id);
      state = state.copyWith(
        users: state.users.where((u) => u.id != id).toList(),
      );
      return true;
    } catch (e) {
      state = state.copyWith(error: _msg(e));
      return false;
    }
  }

  void clearError() => state = state.copyWith(clearError: true);
  String _msg(Object e) => ApiException.from(e).message;
}

final userControllerProvider =
    StateNotifierProvider<UserController, UserState>(
  (ref) => UserController(),
);
