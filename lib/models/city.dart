import 'package:whats_in_store_app/utils/geo.dart';

/// A city the app has stores in, centred on them.
class City {
  final String name;
  final GeoPoint centre;
  final int storeCount;

  const City({
    required this.name,
    required this.centre,
    required this.storeCount,
  });
}
