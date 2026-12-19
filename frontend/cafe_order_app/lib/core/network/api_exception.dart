import 'package:dio/dio.dart';

/// Unified error type thrown by all repository calls.
class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode,
  });

  final String message;
  final int? statusCode;

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden    => statusCode == 403;
  bool get isNotFound     => statusCode == 404;
  bool get isConflict     => statusCode == 409;

  @override
  String toString() => message;

  /// Extracts an [ApiException] from whatever the catch block receives.
  /// Works whether the interceptor wraps it in a [DioException] or throws
  /// it directly (defensive — handles both old and new interceptor style).
  static ApiException from(Object e) {
    if (e is ApiException) return e;
    if (e is DioException && e.error is ApiException) {
      return e.error as ApiException;
    }
    if (e is DioException) {
      final response = e.response;
      if (response != null) {
        String message = 'Something went wrong.';
        final data = response.data;
        if (data is Map<String, dynamic> && data.containsKey('error')) {
          message = data['error'] as String;
        }
        return ApiException(message: message, statusCode: response.statusCode);
      }
      return ApiException(message: e.message ?? 'Network error.');
    }
    // Plain exception — strip the "Exception: " prefix Dart adds
    return ApiException(
        message: e.toString().replaceFirst('Exception: ', ''));
  }
}
