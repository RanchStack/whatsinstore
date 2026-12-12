import 'package:whats_in_store_app/utils/geo.dart';

class Store {
  final String id;
  final String name;
  final String city;
  final String? address;
  final bool isClaimed;

  /// Its map pin, when it has one.
  final GeoPoint? point;

  const Store({
    required this.id,
    required this.name,
    required this.city,
    this.address,
    this.isClaimed = false,
    this.point,
  });

  factory Store.fromMap(Map<String, dynamic> map) {
    return Store(
      id: map['id'] as String,
      name: map['name'] as String,
      city: map['city'] as String,
      address: map['address'] as String?,
      isClaimed: (map['is_claimed'] as bool?) ?? false,
      point:
          map['lat'] == null || map['lng'] == null
              ? null
              : GeoPoint(
                (map['lat'] as num).toDouble(),
                (map['lng'] as num).toDouble(),
              ),
    );
  }

  /// "Name, City" or "Name, Address, City".
  String get label => [
    name,
    if (address != null && address!.isNotEmpty) address!,
    city,
  ].join(', ');
}

/// A store with a few counts, for map pins.
class StoreSummary {
  final Store store;
  final int listingCount;
  final int openRequests;
  final DateTime? lastReportedAt;

  const StoreSummary({
    required this.store,
    this.listingCount = 0,
    this.openRequests = 0,
    this.lastReportedAt,
  });

  factory StoreSummary.fromMap(Map<String, dynamic> map) => StoreSummary(
    store: Store.fromMap(map),
    listingCount: (map['listing_count'] as num?)?.toInt() ?? 0,
    openRequests: (map['open_requests'] as num?)?.toInt() ?? 0,
    lastReportedAt:
        map['last_reported_at'] == null
            ? null
            : DateTime.parse(map['last_reported_at'] as String).toLocal(),
  );
}
