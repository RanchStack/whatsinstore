import 'package:whats_in_store_app/controllers/auth_controller.dart';
import 'package:whats_in_store_app/models/city.dart';
import 'package:whats_in_store_app/models/store.dart';
import 'package:whats_in_store_app/utils/geo.dart';
import 'package:whats_in_store_app/utils/text.dart';

class StoreController {
  static const StoreController instance = StoreController._();
  static const tableName = 'stores';

  const StoreController._();

  /// Stores whose name or city contains [query] (all stores when empty),
  /// nearest first when [near] is given.
  Future<List<Store>> search(String query, {GeoPoint? near}) async {
    final term = cleanText(query);
    var request = supabase
        .from('store_summaries')
        .select('id, name, city, address, is_claimed, lat, lng');
    if (term.isNotEmpty) {
      final pattern = '%${escapeLike(term)}%';
      request = request.or(
        'name.ilike.${quoteFilter(pattern)},city.ilike.${quoteFilter(pattern)}',
      );
    }
    final rows = await request.order('name').limit(near == null ? 50 : 200);
    final stores = rows.map(Store.fromMap).toList();
    if (near == null) return stores;
    double km(Store s) => s.point?.kmTo(near) ?? double.infinity;
    return (stores..sort((a, b) => km(a).compareTo(km(b)))).take(50).toList();
  }

  /// Every store with a map pin, with counts for the map.
  Future<List<StoreSummary>> summaries() async {
    final rows = await supabase
        .from('store_summaries')
        .select()
        .not('lat', 'is', null)
        .limit(1000);
    return rows.map(StoreSummary.fromMap).toList();
  }

  /// The cities the app has stores in, biggest first.
  Future<List<City>> cities() async {
    final byCity = <String, List<StoreSummary>>{};
    for (final s in await summaries()) {
      byCity.putIfAbsent(s.store.city, () => []).add(s);
    }
    final cities = [
      for (final MapEntry(key: name, value: stores) in byCity.entries)
        City(
          name: name,
          storeCount: stores.length,
          centre: GeoPoint(
            stores.map((s) => s.store.point!.lat).reduce((a, b) => a + b) /
                stores.length,
            stores.map((s) => s.store.point!.lng).reduce((a, b) => a + b) /
                stores.length,
          ),
        ),
    ];
    return cities..sort((a, b) => b.storeCount.compareTo(a.storeCount));
  }

  Future<Store> create({
    required String name,
    required String city,
    String? address,

    /// Where it is on the map, when known (the phone's location).
    GeoPoint? at,
  }) async {
    final row =
        await supabase
            .from(tableName)
            .insert({
              'name': cleanText(name),
              'city': cleanText(city),
              'address': nullIfEmpty(address),
              if (at != null)
                'location': 'SRID=4326;POINT(${at.lng} ${at.lat})',
            })
            .select('id, name, city, address, is_claimed')
            .single();
    return Store.fromMap(row);
  }
}
