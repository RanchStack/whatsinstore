import 'package:whats_in_store_app/config/env.dart';
import 'package:whats_in_store_app/models/stock_level.dart';
import 'package:whats_in_store_app/models/store.dart';
import 'package:whats_in_store_app/models/variant.dart';
import 'package:whats_in_store_app/utils/geo.dart';
import 'package:whats_in_store_app/utils/options.dart';

DateTime? _date(Object? value) =>
    value == null ? null : DateTime.parse(value as String).toLocal();

String formatPrice(double price) => '\$${price.toStringAsFixed(2)}';

/// One product at one store (a row of `public.product_listings`): what search results,
/// the home page and the top of the product page show.
class ProductListing {
  final String productId;
  final String name;
  final String? brand;
  final String? description;
  final String? category;
  final String? imagePath;
  final String? createdBy;

  final String storeId;
  final String storeName;
  final String storeCity;
  final String? storeAddress;
  final bool storeIsClaimed;

  final int variantCount;
  final int inStockCount;
  final DateTime lastUpdated;
  final DateTime? reportedAt;
  final String? latestPhotoPath;
  final int openRequests;

  /// The best stock level among the variants; null when no report gives one.
  final StockLevel? topStockLevel;
  final double? minPrice;
  final double? maxPrice;

  /// The store's map pin, when it has one.
  final GeoPoint? storePoint;

  const ProductListing({
    required this.productId,
    required this.name,
    this.brand,
    this.description,
    this.category,
    this.imagePath,
    this.createdBy,
    required this.storeId,
    required this.storeName,
    required this.storeCity,
    this.storeAddress,
    this.storeIsClaimed = false,
    this.variantCount = 1,
    this.inStockCount = 0,
    required this.lastUpdated,
    this.reportedAt,
    this.latestPhotoPath,
    this.openRequests = 0,
    this.topStockLevel,
    this.minPrice,
    this.maxPrice,
    this.storePoint,
  });

  factory ProductListing.fromMap(Map<String, dynamic> map) => ProductListing(
    productId: map['product_id'] as String,
    name: map['name'] as String,
    brand: map['brand'] as String?,
    description: map['description'] as String?,
    category: map['category'] as String?,
    imagePath: map['image_path'] as String?,
    createdBy: map['created_by'] as String?,
    storeId: map['store_id'] as String,
    storeName: map['store_name'] as String,
    storeCity: map['store_city'] as String,
    storeAddress: map['store_address'] as String?,
    storeIsClaimed: (map['store_is_claimed'] as bool?) ?? false,
    variantCount: (map['variant_count'] as num?)?.toInt() ?? 1,
    inStockCount: (map['in_stock_count'] as num?)?.toInt() ?? 0,
    lastUpdated: _date(map['last_updated']) ?? DateTime.now(),
    reportedAt: _date(map['reported_at']),
    latestPhotoPath: map['latest_photo_path'] as String?,
    openRequests: (map['open_requests'] as num?)?.toInt() ?? 0,
    topStockLevel: StockLevel.fromDb(map['top_stock_level'] as String?),
    minPrice: (map['min_price'] as num?)?.toDouble(),
    maxPrice: (map['max_price'] as num?)?.toDouble(),
    storePoint:
        map['store_lat'] == null || map['store_lng'] == null
            ? null
            : GeoPoint(
              (map['store_lat'] as num).toDouble(),
              (map['store_lng'] as num).toDouble(),
            ),
  );

  /// "\$9.50", "from \$5.29" when variants differ, or null without a price.
  String? get priceLabel {
    final min = minPrice;
    if (min == null) return null;
    final price = formatPrice(min);
    return maxPrice != null && maxPrice! > min ? 'from $price' : price;
  }

  /// The newest stock-report photo, else the product's own photo.
  String? get imageUrl =>
      Env.photoUrl(latestPhotoPath) ?? Env.photoUrl(imagePath);

  bool get isRequested => openRequests > 0;

  String get key => '$productId@$storeId';

  Store get store => Store(
    id: storeId,
    name: storeName,
    city: storeCity,
    address: storeAddress,
    isClaimed: storeIsClaimed,
    point: storePoint,
  );
}

/// One variant at one store with its latest stock report (a row of `public.listings`).
class VariantListing {
  final String productId;
  final String storeId;
  final Variant variant;

  final String? reportId;
  final StockLevel? stockLevel;
  final int? quantity;
  final double? price;
  final String? photoPath;
  final bool isOfficial;
  final DateTime? reportedAt;
  final DateTime lastUpdated;
  final int openRequests;

  const VariantListing({
    required this.productId,
    required this.storeId,
    required this.variant,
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

  factory VariantListing.fromMap(Map<String, dynamic> map) => VariantListing(
    productId: map['product_id'] as String,
    storeId: map['store_id'] as String,
    variant: Variant(
      id: map['variant_id'] as String,
      productId: map['product_id'] as String,
      options: parseOptions(map['options']),
      barcode: map['barcode'] as String?,
      imagePath: map['variant_image_path'] as String?,
      discontinuedAt: _date(map['discontinued_at']),
    ),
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

  String get variantId => variant.id;
  String get label => variant.label;
  bool get hasReport => reportId != null;
  String? get imageUrl =>
      Env.photoUrl(photoPath) ?? Env.photoUrl(variant.imagePath);
}

/// Variants in a stable order: still sold first, then by label.
List<VariantListing> sortVariants(List<VariantListing> variants) {
  final sorted = [...variants]..sort((a, b) {
    if (a.variant.isDiscontinued != b.variant.isDiscontinued) {
      return a.variant.isDiscontinued ? 1 : -1;
    }
    return a.label.compareTo(b.label);
  });
  return sorted;
}
