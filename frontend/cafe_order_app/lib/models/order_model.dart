import 'order_item_model.dart';

class OrderModel {
  const OrderModel({
    required this.id,
    required this.dailyOrderNumber,
    required this.createdByUsername,
    required this.createdByFullName,
    required this.status,
    required this.createdAt,
    required this.items,
    required this.totalPrice,
  });

  final int id;
  final int dailyOrderNumber;
  final String createdByUsername;
  final String createdByFullName;
  final String status;
  final DateTime createdAt;
  final List<OrderItemModel> items;
  final double totalPrice;

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>? ?? [];
    return OrderModel(
      id: json['id'] as int,
      dailyOrderNumber: json['dailyOrderNumber'] as int,
      createdByUsername: (json['createdByUsername'] as String?) ?? '',
      createdByFullName: (json['createdByFullName'] as String?) ?? '',
      status: json['status'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      items: rawItems
          .map((e) => OrderItemModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      totalPrice: (json['totalPrice'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'dailyOrderNumber': dailyOrderNumber,
        'createdByUsername': createdByUsername,
        'createdByFullName': createdByFullName,
        'status': status,
        'createdAt': createdAt.toIso8601String(),
        'items': items.map((e) => e.toJson()).toList(),
        'totalPrice': totalPrice,
      };

  OrderModel copyWith({
    int? id,
    int? dailyOrderNumber,
    String? createdByUsername,
    String? createdByFullName,
    String? status,
    DateTime? createdAt,
    List<OrderItemModel>? items,
    double? totalPrice,
  }) {
    return OrderModel(
      id: id ?? this.id,
      dailyOrderNumber: dailyOrderNumber ?? this.dailyOrderNumber,
      createdByUsername: createdByUsername ?? this.createdByUsername,
      createdByFullName: createdByFullName ?? this.createdByFullName,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      items: items ?? this.items,
      totalPrice: totalPrice ?? this.totalPrice,
    );
  }
}
