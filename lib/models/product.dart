import 'package:whats_in_store_app/models/stock_level.dart';

/// Product details as entered in the product form.
class ProductInput {
  final String name;
  final String? brand;
  final String? description;
  final String? size;
  final String? color;
  final String? flavor;

  const ProductInput({
    required this.name,
    this.brand,
    this.description,
    this.size,
    this.color,
    this.flavor,
  });

  Map<String, dynamic> toMap() => {
    'name': name,
    'brand': brand,
    'description': description,
    'size': size,
    'color': color,
    'flavor': flavor,
  };
}

/// A "seen at this store just now" report, as entered in the product form.
class StockReportInput {
  final StockLevel? stockLevel;
  final int? quantity;
  final double? price;

  const StockReportInput({this.stockLevel, this.quantity, this.price});

  Map<String, dynamic> toMap() => {
    'stock_level': stockLevel?.name,
    'quantity': quantity,
    'price': price,
  };
}
