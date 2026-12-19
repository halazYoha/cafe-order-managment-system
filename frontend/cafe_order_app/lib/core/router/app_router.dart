import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/auth_controller.dart';
import '../../screens/auth/login_screen.dart';
import '../../screens/auth/splash_screen.dart';
import '../../screens/admin/admin_shell.dart';
import '../../screens/admin/users_screen.dart';
import '../../screens/admin/categories_screen.dart';
import '../../screens/admin/menu_items_screen.dart';
import '../../screens/admin/admin_orders_screen.dart';
import '../../screens/cashier/cashier_shell.dart';
import '../../screens/cashier/create_order_screen.dart';
import '../../screens/cashier/cashier_orders_screen.dart';
import '../../screens/worker/worker_shell.dart';
import '../../screens/worker/worker_orders_screen.dart';
import '../../screens/shared/order_detail_screen.dart';

class AppRouter extends ChangeNotifier {
  AppRouter(this._ref) {
    _ref.listen<SessionState>(authControllerProvider, (prev, next) {
      // Only notify when meaningful auth state changes — not on every rebuild
      if (prev?.isAuthenticated != next.isAuthenticated ||
          prev?.isLoading != next.isLoading ||
          prev?.role != next.role) {
        notifyListeners();
      }
    });

    _router = GoRouter(
      initialLocation: '/splash',
      refreshListenable: this,
      redirect: _redirect,
      routes: _routes,
    );
  }

  final Ref _ref;
  late final GoRouter _router;

  GoRouter get router => _router;

  String? _redirect(BuildContext context, GoRouterState state) {
    final auth = _ref.read(authControllerProvider);
    final loc = state.matchedLocation;

    if (auth.isLoading) return loc == '/splash' ? null : '/splash';

    if (!auth.isAuthenticated) {
      return loc == '/login' ? null : '/login';
    }

    if (loc == '/splash' || loc == '/login') {
      return switch (auth.role) {
        'ADMIN' => '/admin/users',
        'CASHIER' || 'WAITER' => '/cashier/create',
        'WORKER' => '/worker/orders',
        _ => '/login',
      };
    }

    return null;
  }

  static final List<RouteBase> _routes = [
    GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
    GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),

    // ── Admin shell ──────────────────────────────────────────
    ShellRoute(
      builder: (context, state, child) => AdminShell(child: child),
      routes: [
        GoRoute(path: '/admin/users', builder: (_, __) => const UsersScreen()),
        GoRoute(
            path: '/admin/categories',
            builder: (_, __) => const CategoriesScreen()),
        GoRoute(
            path: '/admin/menu-items',
            builder: (_, __) => const MenuItemsScreen()),
        GoRoute(
            path: '/admin/orders',
            builder: (_, __) => const AdminOrdersScreen()),
        GoRoute(
          path: '/admin/orders/:id',
          builder: (_, s) =>
              OrderDetailScreen(orderId: int.parse(s.pathParameters['id']!)),
        ),
      ],
    ),

    // ── Cashier / Waiter shell ───────────────────────────────
    ShellRoute(
      builder: (context, state, child) => CashierShell(child: child),
      routes: [
        GoRoute(
            path: '/cashier/create',
            builder: (_, __) => const CreateOrderScreen()),
        GoRoute(
            path: '/cashier/orders',
            builder: (_, __) => const CashierOrdersScreen()),
        GoRoute(
          path: '/cashier/orders/:id',
          builder: (_, s) =>
              OrderDetailScreen(orderId: int.parse(s.pathParameters['id']!)),
        ),
      ],
    ),

    // ── Worker shell ─────────────────────────────────────────
    ShellRoute(
      builder: (context, state, child) => WorkerShell(child: child),
      routes: [
        GoRoute(
            path: '/worker/orders',
            builder: (_, __) => const WorkerOrdersScreen()),
        GoRoute(
          path: '/worker/orders/:id',
          builder: (_, s) =>
              OrderDetailScreen(orderId: int.parse(s.pathParameters['id']!)),
        ),
      ],
    ),
  ];
}

// ── Provider ───────────────────────────────────────────────────────────────
// AppRouter is created once per app lifetime. The GoRouter inside it is
// never recreated — only its redirect logic re-runs on auth changes.
final appRouterProvider = Provider<AppRouter>((ref) => AppRouter(ref));

// Convenience provider so main.dart only needs one import.
final routerProvider = Provider<GoRouter>((ref) {
  return ref.watch(appRouterProvider).router;
});
