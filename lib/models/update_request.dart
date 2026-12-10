import 'package:whats_in_store_app/models/listing.dart';

enum RequestStatus { open, answered, cancelled }

/// "Can someone check X at store Y?" (a row of `public.requests`).
/// [variantId] is null when any size/flavor will do.
class UpdateRequest {
  final String id;
  final String productId;
  final String storeId;
  final String? variantId;
  final String requesterId;
  final RequestStatus status;
  final DateTime createdAt;
  final DateTime? answeredAt;

  const UpdateRequest({
    required this.id,
    required this.productId,
    required this.storeId,
    this.variantId,
    required this.requesterId,
    required this.status,
    required this.createdAt,
    this.answeredAt,
  });

  factory UpdateRequest.fromMap(Map<String, dynamic> map) {
    return UpdateRequest(
      id: map['id'] as String,
      productId: map['product_id'] as String,
      storeId: map['store_id'] as String,
      variantId: map['variant_id'] as String?,
      requesterId: map['requester_id'] as String,
      status: RequestStatus.values.byName(map['status'] as String),
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
      answeredAt:
          map['answered_at'] == null
              ? null
              : DateTime.parse(map['answered_at'] as String).toLocal(),
    );
  }

  bool get isOpen => status == RequestStatus.open;
  bool get isAnswered => status == RequestStatus.answered;
  bool get isAnyVariant => variantId == null;

  String get listingKey => '$productId@$storeId';
}

/// A request together with the product listing it's about.
class ListingRequest {
  final ProductListing listing;
  final UpdateRequest request;

  /// The requested size or flavor with its latest stock report; null when any
  /// will do.
  final VariantListing? variant;

  const ListingRequest({
    required this.listing,
    required this.request,
    this.variant,
  });
}
