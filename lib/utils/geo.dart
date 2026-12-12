import 'dart:math' as math;

/// A point on the map.
class GeoPoint {
  final double lat;
  final double lng;

  const GeoPoint(this.lat, this.lng);

  /// Straight-line distance to [other] in kilometres.
  double kmTo(GeoPoint other) {
    const earthKm = 6371.0;
    double rad(double deg) => deg * math.pi / 180;
    final dLat = rad(other.lat - lat), dLng = rad(other.lng - lng);
    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(lat)) *
            math.cos(rad(other.lat)) *
            math.pow(math.sin(dLng / 2), 2);
    return 2 * earthKm * math.asin(math.min(1, math.sqrt(a)));
  }

  /// The rough box [km] around this point (to pre-filter in the database).
  ({double minLat, double maxLat, double minLng, double maxLng}) box(
    double km,
  ) {
    final dLat = km / 111.0;
    final dLng = km / (111.0 * math.max(0.1, math.cos(lat * math.pi / 180)));
    return (
      minLat: lat - dLat,
      maxLat: lat + dLat,
      minLng: lng - dLng,
      maxLng: lng + dLng,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is GeoPoint && other.lat == lat && other.lng == lng;

  @override
  int get hashCode => Object.hash(lat, lng);
}

/// A place to search around, and how far.
class Area {
  final GeoPoint centre;
  final double radiusKm;

  const Area(this.centre, this.radiusKm);

  bool contains(GeoPoint point) => centre.kmTo(point) <= radiusKm;

  @override
  bool operator ==(Object other) =>
      other is Area && other.centre == centre && other.radiusKm == radiusKm;

  @override
  int get hashCode => Object.hash(centre, radiusKm);
}

/// "350 m", "1.2 km", "5 km", "14 km".
String formatDistance(double km) {
  if (km < 1) return '${(km * 1000 / 50).round() * 50} m';
  if (km < 10) {
    final rounded = (km * 10).round() / 10;
    return rounded == rounded.roundToDouble()
        ? '${rounded.round()} km'
        : '${rounded.toStringAsFixed(1)} km';
  }
  return '${km.round()} km';
}
