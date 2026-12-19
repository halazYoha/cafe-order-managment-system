import '../core/constants/api_constants.dart';
import '../core/network/dio_client.dart';
import '../models/user_model.dart';

class LoginResult {
  const LoginResult({
    required this.token,
    required this.userId,
    required this.username,
    required this.fullName,
    required this.role,
  });

  final String token;
  final int userId;
  final String username;
  final String fullName;
  final String role;
}

class AuthRepository {
  final _dio = DioClient.instance.dio;

  Future<LoginResult> login(String username, String password) async {
    final response = await _dio.post(
      ApiConstants.login,
      data: {'username': username, 'password': password},
    );
    final data = response.data as Map<String, dynamic>;
    return LoginResult(
      token: data['token'] as String,
      userId: data['userId'] as int,
      username: data['username'] as String,
      fullName: data['fullName'] as String,
      role: data['role'] as String,
    );
  }

  Future<UserModel> getMe() async {
    final response = await _dio.get(ApiConstants.me);
    return UserModel.fromJson(response.data as Map<String, dynamic>);
  }
}
