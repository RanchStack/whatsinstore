import 'package:whats_in_store_app/controllers/auth_controller.dart';
import 'package:whats_in_store_app/models/store.dart';
import 'package:whats_in_store_app/utils/text.dart';

class StoreController {
  static const StoreController instance = StoreController._();
  static const tableName = 'stores';

  const StoreController._();

  /// Stores whose name or city contains [query] (all stores when empty).
  Future<List<Store>> search(String query) async {
    final term = cleanText(query);
    var request = supabase
        .from(tableName)
        .select('id, name, city, address, is_claimed');
    if (term.isNotEmpty) {
      final pattern = '%${escapeLike(term)}%';
      request = request.or(
        'name.ilike.${quoteFilter(pattern)},city.ilike.${quoteFilter(pattern)}',
      );
    }
    final rows = await request.order('name').limit(50);
    return rows.map(Store.fromMap).toList();
  }

  Future<Store> create({
    required String name,
    required String city,
    String? address,
  }) async {
    final row =
        await supabase
            .from(tableName)
            .insert({
              'name': cleanText(name),
              'city': cleanText(city),
              'address': nullIfEmpty(address),
            })
            .select('id, name, city, address, is_claimed')
            .single();
    return Store.fromMap(row);
  }
}
