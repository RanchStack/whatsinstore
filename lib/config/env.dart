/// Supabase connection settings.
///
/// Defaults point at the `whatsinstore-dev` project. The publishable key is meant to ship
/// inside the app (row-level security protects the data), so it's fine to commit. Override
/// both for another project with:
///   flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=...
class Env {
  static const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://gsfoxyeojycoruzotlfd.supabase.co',
  );

  static const supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_Um610vCjJDOFm_lQxPyufw_ot60i9It',
  );

  static const photosBucket = 'photos';

  /// Map tiles. OpenStreetMap's own servers are fine for development but not
  /// for a released app (see the roadmap's "Before going live"); switch with
  ///   --dart-define=MAP_TILES_URL=https://api.mapbox.com/styles/v1/mapbox/streets-v12/tiles/256/{z}/{x}/{y}@2x?access_token=...
  static const mapTilesUrl = String.fromEnvironment(
    'MAP_TILES_URL',
    defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  );

  /// Public URL for a file in the photos bucket, or null when there's no photo.
  static String? photoUrl(String? path) {
    if (path == null || path.isEmpty) return null;
    return '$supabaseUrl/storage/v1/object/public/$photosBucket/$path';
  }
}
