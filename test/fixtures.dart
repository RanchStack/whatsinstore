import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/models/stock_level.dart';
import 'package:whats_in_store_app/models/update_request.dart';

const testUserId = '11111111-1111-1111-1111-111111111111';
const otherUserId = '22222222-2222-2222-2222-222222222222';
const testProductId = '33333333-3333-3333-3333-333333333333';
const testStoreId = '44444444-4444-4444-4444-444444444444';

Listing honeyListing({
  String? createdBy = otherUserId,
  int openRequests = 1,
  DateTime? lastUpdated,
}) => Listing(
  productId: testProductId,
  name: 'Organic Honey',
  brand: "B's Honey",
  size: '450g',
  createdBy: createdBy,
  storeId: testStoreId,
  storeName: "Nature's Market",
  storeCity: 'Caroline',
  stockLevel: StockLevel.some,
  quantity: 5,
  price: 6.98,
  lastUpdated: lastUpdated ?? DateTime.now().subtract(const Duration(days: 7)),
  openRequests: openRequests,
);

UpdateRequest honeyRequest({
  RequestStatus status = RequestStatus.open,
  DateTime? createdAt,
  DateTime? answeredAt,
}) => UpdateRequest(
  id: '55555555-5555-5555-5555-555555555555',
  productId: testProductId,
  storeId: testStoreId,
  requesterId: testUserId,
  status: status,
  createdAt: createdAt ?? DateTime.now().subtract(const Duration(days: 2)),
  answeredAt: answeredAt,
);
