class ApiConstants {
  ApiConstants._();

  // Physical device over USB: use your machine's local network IP.
  // Android emulator: use http://10.0.2.2:8080/api
  static const String baseUrl = 'http://10.94.38.93:8080/api';

  // Auth
  static const String login = '/auth/login';
  static const String me = '/auth/me';
  static const String register = '/auth/register';

  // Users
  static const String users = '/users';

  // Categories
  static const String categories = '/categories';

  // Menu items
  static const String menuItems = '/menu-items';

  // Orders
  static const String orders = '/orders';
  static const String orderSummary = '/orders/summary';
}
