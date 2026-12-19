import '../core/constants/api_constants.dart';
import '../core/network/dio_client.dart';
import '../models/daily_summary_model.dart';
import '../models/order_model.dart';

class OrderItemRequest {
  const OrderItemRequest({required this.menuItemId, required this.quantity});
  final int menuItemId;
  final int quantity;

  Map<String, dynamic> toJson() => {
        'menuItemId': menuItemId,
        'quantity': quantity,
      };
}

class OrderRepository {
  final _dio = DioClient.instance.dio;

  Future<List<OrderModel>> getAll({String? status}) async {
    final response = await _dio.get(
      ApiConstants.orders,
      queryParameters: status != null ? {'status': status} : null,
    );
    final list = response.data as List<dynamic>;
    return list
        .map((e) => OrderModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<OrderModel> getById(int id) async {
    final response = await _dio.get('${ApiConstants.orders}/$id');
    return OrderModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<DailySummaryModel> getSummary() async {
    final response = await _dio.get(ApiConstants.orderSummary);
    return DailySummaryModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<OrderModel> create(List<OrderItemRequest> items) async {
    final response = await _dio.post(
      ApiConstants.orders,
      data: {'items': items.map((e) => e.toJson()).toList()},
    );
    return OrderModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<OrderModel> updateItems(
      int id, List<OrderItemRequest> items) async {
    final response = await _dio.put(
      '${ApiConstants.orders}/$id',
      data: {'items': items.map((e) => e.toJson()).toList()},
    );
    return OrderModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<OrderModel> updateStatus(int id, String status) async {
    final response = await _dio.put(
      '${ApiConstants.orders}/$id/status',
      data: {'status': status},
    );
    return OrderModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> cancel(int id) async {
    await _dio.delete('${ApiConstants.orders}/$id');
  }
}
