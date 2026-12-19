import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/network/api_exception.dart';
import '../models/category_model.dart';
import '../repositories/category_repository.dart';

class CategoryState {
  const CategoryState({
    this.categories = const [],
    this.isLoading = false,
    this.error,
  });

  final List<CategoryModel> categories;
  final bool isLoading;
  final String? error;

  CategoryState copyWith({
    List<CategoryModel>? categories,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return CategoryState(
      categories: categories ?? this.categories,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class CategoryController extends StateNotifier<CategoryState> {
  CategoryController() : super(const CategoryState());

  final _repo = CategoryRepository();

  Future<void> loadAll() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final cats = await _repo.getAll();
      state = state.copyWith(categories: cats, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _msg(e));
    }
  }

  Future<bool> create({required String name, required String description}) async {
    try {
      final cat = await _repo.create(name: name, description: description);
      state = state.copyWith(categories: [...state.categories, cat]);
      return true;
    } catch (e) {
      state = state.copyWith(error: _msg(e));
      return false;
    }
  }

  Future<bool> update({
    required int id,
    required String name,
    required String description,
  }) async {
    try {
      final updated = await _repo.update(id: id, name: name, description: description);
      state = state.copyWith(
        categories: state.categories.map((c) => c.id == id ? updated : c).toList(),
      );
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
        categories: state.categories.where((c) => c.id != id).toList(),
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

final categoryControllerProvider =
    StateNotifierProvider<CategoryController, CategoryState>(
  (ref) => CategoryController(),
);
