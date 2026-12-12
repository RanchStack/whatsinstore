import 'package:whats_in_store_app/models/stock_level.dart';

/// Product-level details (shared by all its variants).
class ProductInput {
  final String name;
  final String? brand;
  final String? description;
  final String? category;

  const ProductInput({
    required this.name,
    this.brand,
    this.description,
    this.category,
  });

  Map<String, dynamic> toMap() => {
    'name': name,
    'brand': brand,
    'description': description,
    'category': category,
  };
}

/// A "seen at this store just now" report.
class StockReportInput {
  final StockLevel? stockLevel;
  final int? quantity;
  final double? price;

  const StockReportInput({this.stockLevel, this.quantity, this.price});

  bool get isEmpty => stockLevel == null && quantity == null && price == null;

  Map<String, dynamic> toMap() => {
    'stock_level': stockLevel?.name,
    'quantity': quantity,
    'price': price,
  };
}
