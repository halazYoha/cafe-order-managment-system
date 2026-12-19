import '../core/constants/api_constants.dart';
import '../core/network/dio_client.dart';
import '../models/user_model.dart';

class UserRepository {
  final _dio = DioClient.instance.dio;

  Future<List<UserModel>> getAll({String? role}) async {
    final response = await _dio.get(
      ApiConstants.users,
      queryParameters: role != null ? {'role': role} : null,
    );
    final list = response.data as List<dynamic>;
    return list
        .map((e) => UserModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<UserModel> getById(int id) async {
    final response = await _dio.get('${ApiConstants.users}/$id');
    return UserModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<UserModel> create({
    required String fullName,
    required String username,
    required String password,
    required String role,
  }) async {
    final response = await _dio.post(
      ApiConstants.users,
      data: {
        'fullName': fullName,
        'username': username,
        'password': password,
        'role': role,
      },
    );
    return UserModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<UserModel> update({
    required int id,
    required String fullName,
    required String username,
    required String role,
    required bool active,
  }) async {
    final response = await _dio.put(
      '${ApiConstants.users}/$id',
      data: {
        'fullName': fullName,
        'username': username,
        'role': role,
        'active': active,
      },
    );
    return UserModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> resetPassword(int id, String newPassword) async {
    await _dio.put(
      '${ApiConstants.users}/$id/password',
      data: {'newPassword': newPassword},
    );
  }

  Future<void> delete(int id) async {
    await _dio.delete('${ApiConstants.users}/$id');
  }
}
