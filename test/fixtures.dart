import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/models/stock_level.dart';
import 'package:whats_in_store_app/models/update_request.dart';
import 'package:whats_in_store_app/models/variant.dart';
import 'package:whats_in_store_app/utils/geo.dart';

const testUserId = '11111111-1111-1111-1111-111111111111';
const otherUserId = '22222222-2222-2222-2222-222222222222';
const testProductId = '33333333-3333-3333-3333-333333333333';
const testStoreId = '44444444-4444-4444-4444-444444444444';
const creamyId = '66666666-6666-6666-6666-666666666661';
const crunchyId = '66666666-6666-6666-6666-666666666662';

ProductListing honeyListing({
  int openRequests = 1,
  int variantCount = 1,
  bool claimed = false,
  DateTime? lastUpdated,
  String name = 'Organic Honey',
  StockLevel? stock = StockLevel.some,
  int inStockCount = 1,
  double? minPrice = 6.98,
  double? maxPrice = 6.98,
  bool reported = true,
  GeoPoint? storePoint,
}) => ProductListing(
  productId: testProductId,
  name: name,
  brand: "B's Honey",
  createdBy: otherUserId,
  storeId: testStoreId,
  storeName: "Nature's Market",
  storeCity: 'Caroline',
  storeIsClaimed: claimed,
  variantCount: variantCount,
  lastUpdated: lastUpdated ?? DateTime.now().subtract(const Duration(days: 7)),
  openRequests: openRequests,
  topStockLevel: stock,
  inStockCount: inStockCount,
  minPrice: minPrice,
  maxPrice: maxPrice,
  storePoint: storePoint,
  reportedAt:
      reported
          ? lastUpdated ?? DateTime.now().subtract(const Duration(days: 7))
          : null,
);

VariantListing variantListing({
  String id = creamyId,
  Map<String, String> options = const {'size': '450g', 'flavor': 'Creamy'},
  StockLevel? stockLevel = StockLevel.some,
  double? price = 6.98,
  int? quantity = 5,
  bool discontinued = false,
}) => VariantListing(
  productId: testProductId,
  storeId: testStoreId,
  variant: Variant(
    id: id,
    productId: testProductId,
    options: options,
    discontinuedAt: discontinued ? DateTime(2026, 11, 1) : null,
  ),
  reportId: stockLevel == null ? null : 'report-$id',
  stockLevel: stockLevel,
  price: price,
  quantity: quantity,
  reportedAt:
      stockLevel == null
          ? null
          : DateTime.now().subtract(const Duration(hours: 3)),
  lastUpdated: DateTime.now().subtract(const Duration(hours: 3)),
);

List<VariantListing> twoVariants() => [
  variantListing(),
  variantListing(
    id: crunchyId,
    options: const {'size': '450g', 'flavor': 'Crunchy'},
    stockLevel: StockLevel.none,
    price: 7.49,
  ),
];

UpdateRequest honeyRequest({
  String id = '55555555-5555-5555-5555-555555555555',
  RequestStatus status = RequestStatus.open,
  String? variantId,
  DateTime? createdAt,
  DateTime? answeredAt,
}) => UpdateRequest(
  id: id,
  productId: testProductId,
  storeId: testStoreId,
  variantId: variantId,
  requesterId: testUserId,
  status: status,
  createdAt: createdAt ?? DateTime.now().subtract(const Duration(days: 2)),
  answeredAt: answeredAt,
);
