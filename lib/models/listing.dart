import 'package:whats_in_store_app/config/env.dart';
import 'package:whats_in_store_app/models/stock_level.dart';

/// One product at one store, with its latest stock report (a row of `public.listings`).
class Listing {
  final String productId;
  final String name;
  final String? brand;
  final String? barcode;
  final String? description;
  final String? size;
  final String? color;
  final String? flavor;
  final String? imagePath;
  final String? createdBy;

  final String storeId;
  final String storeName;
  final String storeCity;
  final String? storeAddress;
  final bool storeIsClaimed;

  final String? reportId;
  final StockLevel? stockLevel;
  final int? quantity;
  final double? price;
  final String? photoPath;
  final bool isOfficial;
  final DateTime? reportedAt;

  final DateTime lastUpdated;
  final int openRequests;

  const Listing({
    required this.productId,
    required this.name,
    this.brand,
    this.barcode,
    this.description,
    this.size,
    this.color,
    this.flavor,
    this.imagePath,
    this.createdBy,
    required this.storeId,
    required this.storeName,
    required this.storeCity,
    this.storeAddress,
    this.storeIsClaimed = false,
    this.reportId,
    this.stockLevel,
    this.quantity,
    this.price,
    this.photoPath,
    this.isOfficial = false,
    this.reportedAt,
    required this.lastUpdated,
    this.openRequests = 0,
  });

  factory Listing.fromMap(Map<String, dynamic> map) {
    return Listing(
      productId: map['product_id'] as String,
      name: map['name'] as String,
      brand: map['brand'] as String?,
      barcode: map['barcode'] as String?,
      description: map['description'] as String?,
      size: map['size'] as String?,
      color: map['color'] as String?,
      flavor: map['flavor'] as String?,
      imagePath: map['image_path'] as String?,
      createdBy: map['created_by'] as String?,
      storeId: map['store_id'] as String,
      storeName: map['store_name'] as String,
      storeCity: map['store_city'] as String,
      storeAddress: map['store_address'] as String?,
      storeIsClaimed: (map['store_is_claimed'] as bool?) ?? false,
      reportId: map['report_id'] as String?,
      stockLevel: StockLevel.fromDb(map['stock_level'] as String?),
      quantity: (map['quantity'] as num?)?.toInt(),
      price: (map['price'] as num?)?.toDouble(),
      photoPath: map['photo_path'] as String?,
      isOfficial: (map['is_official'] as bool?) ?? false,
      reportedAt: _date(map['reported_at']),
      lastUpdated: _date(map['last_updated']) ?? DateTime.now(),
      openRequests: (map['open_requests'] as num?)?.toInt() ?? 0,
    );
  }

  /// The newest photo: from the latest stock report, else the product's own.
  String? get imageUrl => Env.photoUrl(photoPath) ?? Env.photoUrl(imagePath);

  bool get isRequested => openRequests > 0;

  String get key => '$productId@$storeId';

  static DateTime? _date(Object? value) =>
      value == null ? null : DateTime.parse(value as String).toLocal();
}
