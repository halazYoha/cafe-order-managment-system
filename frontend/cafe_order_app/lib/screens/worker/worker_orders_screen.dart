import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../controllers/order_controller.dart';
import '../../models/order_model.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import 'worker_shell.dart';

class WorkerOrdersScreen extends ConsumerStatefulWidget {
  const WorkerOrdersScreen({super.key});

  @override
  ConsumerState<WorkerOrdersScreen> createState() =>
      _WorkerOrdersScreenState();
}

class _WorkerOrdersScreenState extends ConsumerState<WorkerOrdersScreen> {
  // Workers see PENDING and PREPARING by default
  String _statusFilter = 'PENDING';

  @override
  void initState() {
    super.initState();
    Future.microtask(() =>
        ref.read(orderControllerProvider.notifier).loadAll());
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(orderControllerProvider);
    final filtered = state.orders
        .where((o) => o.status == _statusFilter)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kitchen Orders'),
        actions: [
          // Manual refresh
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () =>
                ref.read(orderControllerProvider.notifier).loadAll(),
          ),
          buildWorkerLogout(context, ref),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(orderControllerProvider.notifier).loadAll(),
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Row(
                  children: [
                    _tab('PENDING', 'Pending',
                        _pendingCount(state.orders)),
                    const SizedBox(width: 8),
                    _tab('PREPARING', 'Preparing',
                        _preparingCount(state.orders)),
                    const SizedBox(width: 8),
                    _tab('COMPLETED', 'Completed', 0, showCount: false),
                  ],
                ),
              ),
            ),
            if (state.isLoading)
              const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()))
            else if (filtered.isEmpty)
              SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.check_circle_outline,
                          size: 64, color: AppColors.statusCompleted),
                      const SizedBox(height: 12),
                      Text(
                        _statusFilter == 'PENDING'
                            ? 'No pending orders'
                            : _statusFilter == 'PREPARING'
                                ? 'Nothing in preparation'
                                : 'No completed orders today',
                        style: AppTextStyles.bodyLarge
                            .copyWith(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _WorkerOrderTile(order: filtered[i]),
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

  int _pendingCount(List<OrderModel> orders) =>
      orders.where((o) => o.status == 'PENDING').length;
  int _preparingCount(List<OrderModel> orders) =>
      orders.where((o) => o.status == 'PREPARING').length;

  Widget _tab(String status, String label, int count,
      {bool showCount = true}) {
    final selected = _statusFilter == status;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _statusFilter = status),
        child: Container(
          padding:
              const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primary
                : AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            children: [
              Text(
                label,
                style: AppTextStyles.labelMedium.copyWith(
                  color: selected
                      ? AppColors.textOnPrimary
                      : AppColors.textSecondary,
                ),
              ),
              if (showCount && count > 0) ...[
                const SizedBox(height: 2),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white24
                        : AppColors.error.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$count',
                    style: AppTextStyles.caption.copyWith(
                      color: selected
                          ? AppColors.textOnPrimary
                          : AppColors.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _WorkerOrderTile extends ConsumerWidget {
  const _WorkerOrderTile({required this.order});
  final OrderModel order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nextStatus =
        order.status == 'PENDING' ? 'PREPARING' : 'COMPLETED';
    final actionLabel =
        order.status == 'PENDING' ? 'Start Preparing' : 'Mark Completed';
    final actionColor = order.status == 'PENDING'
        ? AppColors.statusPreparing
        : AppColors.statusCompleted;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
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
                      Text(order.createdByFullName,
                          style: AppTextStyles.bodyLarge),
                      Text(
                        '${order.items.length} item${order.items.length != 1 ? 's' : ''}',
                        style: AppTextStyles.bodySmall,
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      context.push('/worker/orders/${order.id}'),
                  child: const Text('Details'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 10),
            // Items summary
            ...order.items.map((item) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            '${item.quantity}',
                            style: AppTextStyles.caption.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(item.menuItemName,
                          style: AppTextStyles.bodyMedium),
                    ],
                  ),
                )),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: actionColor),
                onPressed: () async {
                  await ref
                      .read(orderControllerProvider.notifier)
                      .updateStatus(order.id, nextStatus);
                },
                child: Text(actionLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
