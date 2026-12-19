import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../controllers/order_controller.dart';
import '../../models/order_model.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import 'cashier_shell.dart';
import 'create_order_screen.dart';

class CashierOrdersScreen extends ConsumerStatefulWidget {
  const CashierOrdersScreen({super.key});

  @override
  ConsumerState<CashierOrdersScreen> createState() =>
      _CashierOrdersScreenState();
}

class _CashierOrdersScreenState extends ConsumerState<CashierOrdersScreen> {
  String? _statusFilter;

  @override
  void initState() {
    super.initState();
    Future.microtask(
        () => ref.read(orderControllerProvider.notifier).loadAll());
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(orderControllerProvider);
    final filtered = _statusFilter == null
        ? state.orders
        : state.orders.where((o) => o.status == _statusFilter).toList();

    ref.listen<OrderState>(orderControllerProvider, (_, next) {
      if (next.error != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(next.error!)));
        ref.read(orderControllerProvider.notifier).clearError();
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Orders'),
        actions: [buildCashierLogout(context, ref)],
      ),
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(orderControllerProvider.notifier).loadAll(),
        child: CustomScrollView(
          slivers: [
            // Status filter chips
            SliverToBoxAdapter(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _filterChip(null, 'All'),
                      const SizedBox(width: 8),
                      _filterChip('PENDING', 'Pending'),
                      const SizedBox(width: 8),
                      _filterChip('PREPARING', 'Preparing'),
                      const SizedBox(width: 8),
                      _filterChip('COMPLETED', 'Completed'),
                    ],
                  ),
                ),
              ),
            ),
            if (state.isLoading)
              const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()))
            else if (filtered.isEmpty)
              const SliverFillRemaining(
                  child: Center(child: Text('No orders yet.')))
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _CashierOrderCard(order: filtered[i]),
                    ),
                    childCount: filtered.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(String? status, String label) {
    final selected = _statusFilter == status;
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _statusFilter = status),
      selectedColor: AppColors.primary.withValues(alpha: 0.15),
      checkmarkColor: AppColors.primary,
      labelStyle: AppTextStyles.labelMedium.copyWith(
        color: selected ? AppColors.primary : AppColors.textSecondary,
      ),
    );
  }
}

// ── Cashier order card ─────────────────────────────────────────────────────
// Shows order info + Edit and Cancel buttons only when status is PENDING.
// Detail view is available for all statuses.
class _CashierOrderCard extends ConsumerWidget {
  const _CashierOrderCard({required this.order});
  final OrderModel order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPending = order.status == 'PENDING';

    final (statusColor, statusLabel) = switch (order.status) {
      'PENDING' => (AppColors.statusPending, 'Pending'),
      'PREPARING' => (AppColors.statusPreparing, 'Preparing'),
      'COMPLETED' => (AppColors.statusCompleted, 'Completed'),
      _ => (AppColors.textSecondary, order.status),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header row ──────────────────────────────────
            Row(
              children: [
                // Order number badge
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: Text(
                      '#${order.dailyOrderNumber}',
                      style: AppTextStyles.titleMedium
                          .copyWith(color: AppColors.primary),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${order.items.length} item${order.items.length != 1 ? 's' : ''}',
                        style: AppTextStyles.bodyMedium,
                      ),
                      Text(
                        'ETB ${order.totalPrice.toStringAsFixed(2)}',
                        style: AppTextStyles.price,
                      ),
                    ],
                  ),
                ),
                // Status badge
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    statusLabel,
                    style: AppTextStyles.caption.copyWith(
                      color: statusColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),

            // ── Items summary ────────────────────────────────
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 10),
            ...order.items.map((item) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            '${item.quantity}',
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(item.menuItemName,
                            style: AppTextStyles.bodyMedium),
                      ),
                      Text(
                        'ETB ${item.subtotal.toStringAsFixed(2)}',
                        style: AppTextStyles.bodySmall,
                      ),
                    ],
                  ),
                )),

            // ── Action buttons ───────────────────────────────
            const SizedBox(height: 12),
            Row(
              children: [
                // View details — always available
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    label: const Text('Details'),
                    onPressed: () =>
                        context.push('/cashier/orders/${order.id}'),
                  ),
                ),
                if (isPending) ...[
                  const SizedBox(width: 8),
                  // Edit — PENDING only
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Edit'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.info,
                        side: const BorderSide(color: AppColors.info),
                      ),
                      onPressed: () => _openEdit(context),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Cancel — PENDING only
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.cancel_outlined, size: 18),
                      label: const Text('Cancel'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.error),
                      ),
                      onPressed: () => _confirmCancel(context, ref),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Open the create/edit screen pre-filled with this order's items
  void _openEdit(BuildContext context) {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (_) => CreateOrderScreen(editOrder: order),
      ),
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
            style: TextButton.styleFrom(
                foregroundColor: AppColors.error),
            child: const Text('Cancel Order'),
          ),
        ],
      ),
    );
    if (ok == true) {
      ref.read(orderControllerProvider.notifier).cancel(order.id);
    }
  }
}
