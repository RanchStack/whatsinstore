import 'package:whats_in_store_app/utils/geo.dart';

/// A city, town or village to search around.
class City {
  final String name;

  /// "AB", "BC"...; null for a city known only from its stores.
  final String? province;
  final GeoPoint centre;

  /// How many stores the app has around it (0 when not counted).
  final int storeCount;

  const City({
    required this.name,
    required this.centre,
    this.province,
    this.storeCount = 0,
  });

  /// "Edmonton, AB".
  String get label => province == null ? name : '$name, $province';
}
