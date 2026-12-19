import '../core/constants/api_constants.dart';
import '../core/network/dio_client.dart';
import '../models/menu_item_model.dart';

class MenuItemRepository {
  final _dio = DioClient.instance.dio;

  Future<List<MenuItemModel>> getAll({
    int? categoryId,
    String? search,
    bool? available,
  }) async {
    final queryParams = <String, dynamic>{};
    if (categoryId != null) queryParams['categoryId'] = categoryId;
    if (search != null && search.isNotEmpty) queryParams['search'] = search;
    if (available != null) queryParams['available'] = available;

    final response = await _dio.get(
      ApiConstants.menuItems,
      queryParameters: queryParams.isNotEmpty ? queryParams : null,
    );
    final list = response.data as List<dynamic>;
    return list
        .map((e) => MenuItemModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<MenuItemModel> getById(int id) async {
    final response = await _dio.get('${ApiConstants.menuItems}/$id');
    return MenuItemModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<MenuItemModel> create({
    required int categoryId,
    required String name,
    required String description,
    required double price,
    required bool available,
  }) async {
    final response = await _dio.post(
      ApiConstants.menuItems,
      data: {
        'categoryId': categoryId,
        'name': name,
        'description': description,
        'price': price,
        'available': available,
      },
    );
    return MenuItemModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<MenuItemModel> update({
    required int id,
    required int categoryId,
    required String name,
    required String description,
    required double price,
    required bool available,
  }) async {
    final response = await _dio.put(
      '${ApiConstants.menuItems}/$id',
      data: {
        'categoryId': categoryId,
        'name': name,
        'description': description,
        'price': price,
        'available': available,
      },
    );
    return MenuItemModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> delete(int id) async {
    await _dio.delete('${ApiConstants.menuItems}/$id');
  }
}
