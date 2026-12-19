class DailySummaryModel {
  const DailySummaryModel({
    required this.date,
    required this.completedOrders,
    required this.totalSales,
  });

  final String date;
  final int completedOrders;
  final double totalSales;

  factory DailySummaryModel.fromJson(Map<String, dynamic> json) {
    return DailySummaryModel(
      date: json['date'] as String,
      completedOrders: json['completedOrders'] as int,
      totalSales: (json['totalSales'] as num).toDouble(),
    );
  }
}
