import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/network/api_exception.dart';
import '../models/order_model.dart';
import '../models/daily_summary_model.dart';
import '../repositories/order_repository.dart';

// ── State ──────────────────────────────────────────────────────────────────

class OrderState {
  const OrderState({
    this.orders = const [],
    this.isLoading = false,
    this.error,
  });

  final List<OrderModel> orders;
  final bool isLoading;
  final String? error;

  OrderState copyWith({
    List<OrderModel>? orders,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return OrderState(
      orders: orders ?? this.orders,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

// ── Controller ─────────────────────────────────────────────────────────────

class OrderController extends StateNotifier<OrderState> {
  OrderController() : super(const OrderState());

  final _repo = OrderRepository();

  Future<void> loadAll({String? status}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final orders = await _repo.getAll(status: status);
      state = state.copyWith(orders: orders, isLoading: false);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: _msg(e),
      );
    }
  }

  Future<OrderModel?> create(List<OrderItemRequest> items) async {
    try {
      final order = await _repo.create(items);
      state = state.copyWith(orders: [order, ...state.orders]);
      return order;
    } catch (e) {
      state = state.copyWith(error: _msg(e));
      return null;
    }
  }

  Future<bool> updateStatus(int id, String status) async {
    try {
      final updated = await _repo.updateStatus(id, status);
      state = state.copyWith(
        orders: state.orders.map((o) => o.id == id ? updated : o).toList(),
      );
      return true;
    } catch (e) {
      state = state.copyWith(error: _msg(e));
      return false;
    }
  }

  Future<OrderModel?> updateItems(int id, List<OrderItemRequest> items) async {
    try {
      final updated = await _repo.updateItems(id, items);
      state = state.copyWith(
        orders: state.orders.map((o) => o.id == id ? updated : o).toList(),
      );
      return updated;
    } catch (e) {
      state = state.copyWith(error: _msg(e));
      return null;
    }
  }

  Future<bool> cancel(int id) async {
    try {
      await _repo.cancel(id);
      state = state.copyWith(
        orders: state.orders.where((o) => o.id != id).toList(),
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

// ── Providers ──────────────────────────────────────────────────────────────

final orderControllerProvider =
    StateNotifierProvider<OrderController, OrderState>(
  (ref) => OrderController(),
);

// Summary provider — loads independently
final dailySummaryProvider = FutureProvider<DailySummaryModel>((ref) async {
  return OrderRepository().getSummary();
});
