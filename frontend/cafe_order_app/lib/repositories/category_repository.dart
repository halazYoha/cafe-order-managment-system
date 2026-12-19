import '../core/constants/api_constants.dart';
import '../core/network/dio_client.dart';
import '../models/category_model.dart';

class CategoryRepository {
  final _dio = DioClient.instance.dio;

  Future<List<CategoryModel>> getAll() async {
    final response = await _dio.get(ApiConstants.categories);
    final list = response.data as List<dynamic>;
    return list
        .map((e) => CategoryModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<CategoryModel> getById(int id) async {
    final response = await _dio.get('${ApiConstants.categories}/$id');
    return CategoryModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<CategoryModel> create({
    required String name,
    required String description,
  }) async {
    final response = await _dio.post(
      ApiConstants.categories,
      data: {'name': name, 'description': description},
    );
    return CategoryModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<CategoryModel> update({
    required int id,
    required String name,
    required String description,
  }) async {
    final response = await _dio.put(
      '${ApiConstants.categories}/$id',
      data: {'name': name, 'description': description},
    );
    return CategoryModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> delete(int id) async {
    await _dio.delete('${ApiConstants.categories}/$id');
  }
}
