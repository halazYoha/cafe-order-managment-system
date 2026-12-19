import 'package:dio/dio.dart';
import '../constants/api_constants.dart';
import '../storage/secure_storage.dart';
import 'api_exception.dart';

class DioClient {
  DioClient._() {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    _dio.interceptors.addAll([
      _AuthInterceptor(),
      _ErrorInterceptor(),
    ]);
  }

  static final DioClient _instance = DioClient._();
  static DioClient get instance => _instance;

  late final Dio _dio;
  Dio get dio => _dio;
}

// ── JWT interceptor ────────────────────────────────────────────────────────
class _AuthInterceptor extends Interceptor {
  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await SecureStorage.getToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }
}

// ── Error interceptor ──────────────────────────────────────────────────────
// Converts every DioException into an ApiException and rejects it properly
// through the handler so it surfaces in the caller's catch block.
class _ErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final apiEx = _toApiException(err);

    // Wrap back into a DioException so Dio's pipeline stays intact,
    // but carry the ApiException as the inner error. Callers unwrap it.
    handler.reject(
      DioException(
        requestOptions: err.requestOptions,
        response: err.response,
        type: err.type,
        error: apiEx,
      ),
      true, // callFollowingErrorInterceptor = true (keeps chain intact)
    );
  }

  ApiException _toApiException(DioException err) {
    final response = err.response;

    if (response != null) {
      String message = 'Something went wrong.';
      final data = response.data;
      if (data is Map<String, dynamic> && data.containsKey('error')) {
        message = data['error'] as String;
      }
      return ApiException(message: message, statusCode: response.statusCode);
    }

    if (err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.receiveTimeout) {
      return const ApiException(
          message: 'Connection timed out. Check your network.');
    }

    if (err.type == DioExceptionType.connectionError) {
      return const ApiException(
          message: 'Could not reach the server. Make sure the backend is running.');
    }

    return ApiException(message: err.message ?? 'Network error.');
  }
}
