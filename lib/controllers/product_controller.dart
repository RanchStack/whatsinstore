import 'package:camera/camera.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:whats_in_store_app/config/env.dart';
import 'package:whats_in_store_app/controllers/auth_controller.dart';
import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/models/product.dart';
import 'package:whats_in_store_app/utils/text.dart';

enum SearchFilter { name, store, city }

enum SearchSort { name, lastUpdated, isRequested }

class ProductController {
  static const ProductController instance = ProductController._();
  static const maxPhotoBytes = 1024 * 1024; // matches the bucket's limit

  const ProductController._();

  /// Uploads a photo into the signed-in user's folder and returns its storage path.
  Future<String> uploadPhoto(XFile image) async {
    final user = supabase.auth.currentUser;
    if (user == null) throw StateError('Not signed in');

    final bytes = await image.readAsBytes();
    if (bytes.length > maxPhotoBytes) {
      throw StateError('Photo is too large (max 1 MB)');
    }

    final path = '${user.id}/${DateTime.now().millisecondsSinceEpoch}.jpg';
    await supabase.storage
        .from(Env.photosBucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );
    return path;
  }

  /// Creates a product at [storeId] and records the first stock report there.
  Future<Listing> create(
    ProductInput product,
    String storeId,
    StockReportInput report,
    XFile? image,
  ) async {
    final photoPath = image != null ? await uploadPhoto(image) : null;

    final row =
        await supabase
            .from('products')
            .insert({
              ...product.toMap(),
              'store_id': storeId,
              'image_path': photoPath,
            })
            .select('id')
            .single();
    final productId = row['id'] as String;

    await supabase.from('stock_reports').insert({
      ...report.toMap(),
      'product_id': productId,
      'store_id': storeId,
      'photo_path': photoPath,
    });

    return getListing(productId, storeId);
  }

  /// Posts a new stock report. Any open requests for this product at this store
  /// are answered by the database. Product details are saved too when [details]
  /// is given (only the product's creator or the store's team may change them).
  Future<Listing> reportStock(
    Listing listing,
    StockReportInput report,
    XFile? image, {
    ProductInput? details,
  }) async {
    final photoPath = image != null ? await uploadPhoto(image) : null;

    if (details != null) {
      await supabase
          .from('products')
          .update(details.toMap())
          .eq('id', listing.productId);
    }

    await supabase.from('stock_reports').insert({
      ...report.toMap(),
      'product_id': listing.productId,
      'store_id': listing.storeId,
      'photo_path': photoPath,
    });

    return getListing(listing.productId, listing.storeId);
  }

  Future<Listing> getListing(String productId, String storeId) async {
    final row =
        await supabase
            .from('listings')
            .select()
            .eq('product_id', productId)
            .eq('store_id', storeId)
            .single();
    return Listing.fromMap(row);
  }

  /// Listings for these (productId, storeId) pairs, keyed by `productId@storeId`.
  Future<Map<String, Listing>> getListings(
    Iterable<(String, String)> pairs,
  ) async {
    final productIds = pairs.map((p) => p.$1).toSet().toList();
    if (productIds.isEmpty) return {};
    final rows = await supabase
        .from('listings')
        .select()
        .inFilter('product_id', productIds);
    final wanted = pairs.map((p) => '${p.$1}@${p.$2}').toSet();
    return {
      for (final listing in rows.map(Listing.fromMap))
        if (wanted.contains(listing.key)) listing.key: listing,
    };
  }

  Future<List<Listing>> search(
    String searchTerm,
    SearchFilter filter,
    SearchSort sortBy,
  ) async {
    final term = cleanText(searchTerm);
    var query = supabase.from('listings').select();

    if (term.isNotEmpty) {
      final column = switch (filter) {
        SearchFilter.name => 'name',
        SearchFilter.store => 'store_name',
        SearchFilter.city => 'store_city',
      };
      query = query.ilike(column, '%${escapeLike(term)}%');
    }

    final rows = await switch (sortBy) {
      SearchSort.name => query.order('name', ascending: true),
      SearchSort.lastUpdated => query.order('last_updated', ascending: false),
      SearchSort.isRequested => query
          .order('open_requests', ascending: false)
          .order('last_updated', ascending: false),
    }.limit(100);

    return rows.map(Listing.fromMap).toList();
  }
}
