import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../models/order_model.dart';
import '../../models/order_item_model.dart';
import '../../repositories/order_repository.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/order_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../cashier/create_order_screen.dart';

class OrderDetailScreen extends ConsumerStatefulWidget {
  const OrderDetailScreen({super.key, required this.orderId});
  final int orderId;

  @override
  ConsumerState<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends ConsumerState<OrderDetailScreen> {
  OrderModel? _order;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final o = await OrderRepository().getById(widget.orderId);
      setState(() {
        _order = o;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(currentRoleProvider);
    final session = ref.watch(authControllerProvider);

    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Order Detail'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => context.pop(),
          ),
        ),
        body: Center(child: Text(_error!)),
      );
    }

    final order = _order!;
    final isPending = order.status == 'PENDING';

    // Cashier/Waiter can edit and cancel only their own PENDING orders
    final isCashierRole = role == 'CASHIER' || role == 'WAITER';
    final isOwner = session.user?.username == order.createdByUsername;
    final canEditCancel = isCashierRole && isOwner && isPending;

    // Worker sees status-advance button (not cashier actions)
    final isWorker = role == 'WORKER';
    final canAdvanceStatus = isWorker && order.status != 'COMPLETED';

    return Scaffold(
      appBar: AppBar(
        title: Text('Order #${order.dailyOrderNumber}'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _InfoCard(order: order),
          const SizedBox(height: 16),
          _ItemsCard(items: order.items),
          const SizedBox(height: 16),
          _TotalRow(total: order.totalPrice),

          // ── Worker actions (status advance) ─────────────
          if (canAdvanceStatus) ...[
            const SizedBox(height: 24),
            _WorkerStatusActions(order: order, onUpdated: _load),
          ],

          // ── Cashier/Waiter actions (edit / cancel) ───────
          if (canEditCancel) ...[
            const SizedBox(height: 24),
            _CashierActions(order: order),
          ],
        ],
      ),
    );
  }
}

// ── Info card ──────────────────────────────────────────────────────────────

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.order});
  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    final (statusColor, statusLabel) = switch (order.status) {
      'PENDING' => (AppColors.statusPending, 'Pending'),
      'PREPARING' => (AppColors.statusPreparing, 'Preparing'),
      'COMPLETED' => (AppColors.statusCompleted, 'Completed'),
      _ => (AppColors.textSecondary, order.status),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(
                child: Text('Order #${order.dailyOrderNumber}',
                    style: AppTextStyles.titleLarge),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(statusLabel,
                    style: AppTextStyles.labelMedium
                        .copyWith(color: statusColor)),
              ),
            ]),
            const SizedBox(height: 8),
            const Divider(),
            const SizedBox(height: 8),
            _infoRow('Created by', order.createdByFullName),
            const SizedBox(height: 4),
            _infoRow('Time', _fmtDateTime(order.createdAt)),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) => Row(
        children: [
          Text('$label: ', style: AppTextStyles.bodySmall),
          Text(value, style: AppTextStyles.bodyMedium),
        ],
      );

  String _fmtDateTime(DateTime dt) =>
      '${dt.year}-${_p(dt.month)}-${_p(dt.day)} ${_p(dt.hour)}:${_p(dt.minute)}';

  String _p(int v) => v.toString().padLeft(2, '0');
}

// ── Items card ─────────────────────────────────────────────────────────────

class _ItemsCard extends StatelessWidget {
  const _ItemsCard({required this.items});
  final List<OrderItemModel> items;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Items', style: AppTextStyles.titleMedium),
            const SizedBox(height: 12),
            ...items.map((item) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.menuItemName,
                                style: AppTextStyles.bodyLarge),
                            Text(
                              'ETB ${item.unitPrice.toStringAsFixed(2)} × ${item.quantity}',
                              style: AppTextStyles.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Text(
                        'ETB ${item.subtotal.toStringAsFixed(2)}',
                        style: AppTextStyles.price,
                      ),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }
}

// ── Total row ──────────────────────────────────────────────────────────────

class _TotalRow extends StatelessWidget {
  const _TotalRow({required this.total});
  final double total;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text('Total', style: AppTextStyles.titleMedium),
          Text(
            'ETB ${total.toStringAsFixed(2)}',
            style: AppTextStyles.titleLarge.copyWith(color: AppColors.accent),
          ),
        ],
      ),
    );
  }
}

// ── Worker status-advance actions ──────────────────────────────────────────
// WORKER only. Completely independent of cashier actions.

class _WorkerStatusActions extends ConsumerWidget {
  const _WorkerStatusActions({
    required this.order,
    required this.onUpdated,
  });
  final OrderModel order;
  final VoidCallback onUpdated;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nextStatus =
        order.status == 'PENDING' ? 'PREPARING' : 'COMPLETED';
    final label =
        order.status == 'PENDING' ? 'Start Preparing' : 'Mark Completed';
    final color = order.status == 'PENDING'
        ? AppColors.statusPreparing
        : AppColors.statusCompleted;

    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(backgroundColor: color),
        onPressed: () async {
          final ok = await ref
              .read(orderControllerProvider.notifier)
              .updateStatus(order.id, nextStatus);
          if (ok) onUpdated();
        },
        child: Text(label),
      ),
    );
  }
}

// ── Cashier/Waiter edit & cancel actions ───────────────────────────────────
// CASHIER / WAITER only, own orders, PENDING status only.
// Worker never sees this widget — the caller checks canEditCancel.

class _CashierActions extends ConsumerWidget {
  const _CashierActions({required this.order});
  final OrderModel order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        // Edit button
        Expanded(
          child: OutlinedButton.icon(
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit Order'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.info,
              side: const BorderSide(color: AppColors.info),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: () {
              Navigator.of(context, rootNavigator: true).push(
                MaterialPageRoute(
                  builder: (_) => CreateOrderScreen(editOrder: order),
                ),
              );
            },
          ),
        ),
        const SizedBox(width: 12),
        // Cancel button
        Expanded(
          child: OutlinedButton.icon(
            icon: const Icon(Icons.cancel_outlined),
            label: const Text('Cancel Order'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.error,
              side: const BorderSide(color: AppColors.error),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: () => _confirmCancel(context, ref),
          ),
        ),
      ],
    );
  }

  Future<void> _confirmCancel(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      useRootNavigator: true,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel order'),
        content: Text(
            'Cancel Order #${order.dailyOrderNumber}? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.of(ctx, rootNavigator: true).pop(false),
            child: const Text('Keep it'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.of(ctx, rootNavigator: true).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Cancel Order'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await ref.read(orderControllerProvider.notifier).cancel(order.id);
      if (context.mounted) context.pop(); // back to orders list
    }
  }
}
