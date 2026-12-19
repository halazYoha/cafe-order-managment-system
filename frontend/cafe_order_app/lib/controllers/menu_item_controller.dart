import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/network/api_exception.dart';
import '../models/menu_item_model.dart';
import '../repositories/menu_item_repository.dart';

class MenuItemState {
  const MenuItemState({
    this.items = const [],
    this.isLoading = false,
    this.error,
  });

  final List<MenuItemModel> items;
  final bool isLoading;
  final String? error;

  MenuItemState copyWith({
    List<MenuItemModel>? items,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return MenuItemState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class MenuItemController extends StateNotifier<MenuItemState> {
  MenuItemController() : super(const MenuItemState());

  final _repo = MenuItemRepository();

  Future<void> loadAll({int? categoryId, String? search, bool? available}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final items = await _repo.getAll(
        categoryId: categoryId,
        search: search,
        available: available,
      );
      state = state.copyWith(items: items, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _msg(e));
    }
  }

  Future<bool> create({
    required int categoryId,
    required String name,
    required String description,
    required double price,
    required bool available,
  }) async {
    try {
      final item = await _repo.create(
        categoryId: categoryId,
        name: name,
        description: description,
        price: price,
        available: available,
      );
      state = state.copyWith(items: [...state.items, item]);
      return true;
    } catch (e) {
      state = state.copyWith(error: _msg(e));
      return false;
    }
  }

  Future<bool> update({
    required int id,
    required int categoryId,
    required String name,
    required String description,
    required double price,
    required bool available,
  }) async {
    try {
      final updated = await _repo.update(
        id: id,
        categoryId: categoryId,
        name: name,
        description: description,
        price: price,
        available: available,
      );
      state = state.copyWith(
        items: state.items.map((i) => i.id == id ? updated : i).toList(),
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
        items: state.items.where((i) => i.id != id).toList(),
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

final menuItemControllerProvider =
    StateNotifierProvider<MenuItemController, MenuItemState>(
  (ref) => MenuItemController(),
);
