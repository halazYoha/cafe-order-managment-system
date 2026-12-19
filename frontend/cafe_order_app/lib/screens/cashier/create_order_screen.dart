import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../controllers/menu_item_controller.dart';
import '../../controllers/category_controller.dart';
import '../../controllers/order_controller.dart';
import '../../models/menu_item_model.dart';
import '../../models/order_model.dart';
import '../../repositories/order_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import 'cashier_shell.dart';

// Cart item: menuItem + quantity
class _CartItem {
  _CartItem({required this.item, required this.quantity});
  final MenuItemModel item;
  int quantity;
}

class CreateOrderScreen extends ConsumerStatefulWidget {
  /// Pass [editOrder] to pre-fill the cart for editing an existing PENDING order.
  const CreateOrderScreen({super.key, this.editOrder});
  final OrderModel? editOrder;

  @override
  ConsumerState<CreateOrderScreen> createState() => _CreateOrderScreenState();
}

class _CreateOrderScreenState extends ConsumerState<CreateOrderScreen> {
  final Map<int, _CartItem> _cart = {};
  final _searchCtrl = TextEditingController();
  int? _selectedCategoryId;
  bool _submitting = false;

  bool get _isEditing => widget.editOrder != null;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await ref.read(menuItemControllerProvider.notifier).loadAll(available: true);
      await ref.read(categoryControllerProvider.notifier).loadAll();
      // Pre-fill cart when editing
      if (_isEditing) {
        final menuItems = ref.read(menuItemControllerProvider).items;
        for (final oi in widget.editOrder!.items) {
          final found = menuItems.where((m) => m.id == oi.menuItemId);
          if (found.isNotEmpty) {
            setState(() {
              _cart[oi.menuItemId] =
                  _CartItem(item: found.first, quantity: oi.quantity);
            });
          }
        }
      }
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  int get _totalQty =>
      _cart.values.fold(0, (sum, ci) => sum + ci.quantity);
  double get _totalPrice => // ignore: unused_element
      _cart.values.fold(0.0, (sum, ci) => sum + ci.item.price * ci.quantity);

  List<MenuItemModel> get _filtered {
    final items = ref.read(menuItemControllerProvider).items;
    return items.where((i) {
      final matchCat =
          _selectedCategoryId == null || i.categoryId == _selectedCategoryId;
      final q = _searchCtrl.text.toLowerCase();
      final matchSearch = q.isEmpty || i.name.toLowerCase().contains(q);
      return matchCat && matchSearch;
    }).toList();
  }

  void _addToCart(MenuItemModel item) {
    setState(() {
      if (_cart.containsKey(item.id)) {
        _cart[item.id]!.quantity++;
      } else {
        _cart[item.id] = _CartItem(item: item, quantity: 1);
      }
    });
  }

  void _removeFromCart(int itemId) {
    setState(() {
      if (_cart.containsKey(itemId)) {
        if (_cart[itemId]!.quantity > 1) {
          _cart[itemId]!.quantity--;
        } else {
          _cart.remove(itemId);
        }
      }
    });
  }

  Future<void> _submit() async {
    if (_cart.isEmpty) return;
    setState(() => _submitting = true);

    final requests = _cart.values
        .map((ci) =>
            OrderItemRequest(menuItemId: ci.item.id, quantity: ci.quantity))
        .toList();

    if (_isEditing) {
      // Edit existing order
      final updated = await ref
          .read(orderControllerProvider.notifier)
          .updateItems(widget.editOrder!.id, requests);

      setState(() => _submitting = false);
      if (!mounted) return;

      if (updated != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Order #${updated.dailyOrderNumber} updated!'),
            backgroundColor: AppColors.success,
          ),
        );
        // Opened via Navigator.push, so pop back instead of go_router navigation
        if (context.mounted) context.pop();
      } else {
        final err = ref.read(orderControllerProvider).error ??
            'Failed to update order';
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(err)));
        ref.read(orderControllerProvider.notifier).clearError();
      }
    } else {
      // Create new order
      final order =
          await ref.read(orderControllerProvider.notifier).create(requests);

      setState(() => _submitting = false);
      if (!mounted) return;

      if (order != null) {
        _cart.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Order #${order.dailyOrderNumber} placed!'),
            backgroundColor: AppColors.success,
          ),
        );
        context.go('/cashier/orders');
      } else {
        final err = ref.read(orderControllerProvider).error ??
            'Failed to place order';
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(err)));
        ref.read(orderControllerProvider.notifier).clearError();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final menuState = ref.watch(menuItemControllerProvider);
    final catState = ref.watch(categoryControllerProvider);
    final visibleItems = _filtered;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing
            ? 'Edit Order #${widget.editOrder!.dailyOrderNumber}'
            : 'New Order'),
        leading: _isEditing
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => context.pop(),
              )
            : null,
        actions: [buildCashierLogout(context, ref)],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search menu…',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() {});
                        },
                      )
                    : null,
                filled: true,
                fillColor: AppColors.surface,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          // Category filter chips
          if (catState.categories.isNotEmpty)
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: const Text('All'),
                      selected: _selectedCategoryId == null,
                      onSelected: (_) =>
                          setState(() => _selectedCategoryId = null),
                    ),
                  ),
                  ...catState.categories
                      .where((c) => c.active)
                      .map((c) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(c.name),
                              selected: _selectedCategoryId == c.id,
                              onSelected: (_) =>
                                  setState(() => _selectedCategoryId = c.id),
                            ),
                          )),
                ],
              ),
            ),

          // Menu list
          Expanded(
            child: menuState.isLoading
                ? const Center(child: CircularProgressIndicator())
                : visibleItems.isEmpty
                    ? const Center(child: Text('No items found.'))
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: visibleItems.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: 8),
                        itemBuilder: (ctx, i) {
                          final item = visibleItems[i];
                          final inCart = _cart[item.id];
                          return Card(
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              title: Text(item.name,
                                  style: AppTextStyles.titleMedium),
                              subtitle: Text(item.categoryName,
                                  style: AppTextStyles.bodySmall),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'ETB ${item.price.toStringAsFixed(2)}',
                                    style: AppTextStyles.price,
                                  ),
                                  const SizedBox(width: 12),
                                  if (inCart != null)
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(
                                              Icons.remove_circle_outline),
                                          onPressed: () =>
                                              _removeFromCart(item.id),
                                          color: AppColors.primary,
                                          iconSize: 22,
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8),
                                          child: Text('${inCart.quantity}',
                                              style:
                                                  AppTextStyles.titleMedium),
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                              Icons.add_circle_outline),
                                          onPressed: () => _addToCart(item),
                                          color: AppColors.primary,
                                          iconSize: 22,
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(),
                                        ),
                                      ],
                                    )
                                  else
                                    IconButton(
                                      icon: const Icon(
                                          Icons.add_circle_outline),
                                      onPressed: () => _addToCart(item),
                                      color: AppColors.primary,
                                      iconSize: 26,
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),

          // Cart summary bar
          if (_cart.isNotEmpty)
            SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black12,
                        blurRadius: 8,
                        offset: Offset(0, -2)),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                              '$_totalQty item${_totalQty != 1 ? 's' : ''}',
                              style: AppTextStyles.bodySmall),
                          Text(
                            'ETB ${_totalPrice.toStringAsFixed(2)}',
                            style: AppTextStyles.titleLarge
                                .copyWith(color: AppColors.primary),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: _submitting ? null : _submit,
                      icon: _submitting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.textOnPrimary))
                          : Icon(_isEditing ? Icons.save : Icons.send),
                      label: Text(_isEditing ? 'Save Changes' : 'Place Order'),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
