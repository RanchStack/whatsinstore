import 'package:flutter/foundation.dart' show setEquals;
import 'package:camera/camera.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:whats_in_store_app/config/env.dart';
import 'package:whats_in_store_app/controllers/auth_controller.dart';
import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/models/product.dart';
import 'package:whats_in_store_app/models/product_edit.dart';
import 'package:whats_in_store_app/models/variant.dart';
import 'package:whats_in_store_app/utils/geo.dart';
import 'package:whats_in_store_app/utils/text.dart';

enum SearchSort {
  lastUpdated('Newest'),
  nearest('Nearest'),
  priceLow('Lowest price'),
  priceHigh('Highest price'),
  name('A–Z'),
  mostRequested('Most requested');

  final String label;
  const SearchSort(this.label);
}

/// What the browse page is showing: search text, filters and order.
class ProductQuery {
  /// Matches the product, brand, store or city. Blank shows everything.
  final String term;
  final bool inStockOnly;

  /// Only products someone is waiting for a stock check on.
  final bool requestedOnly;
  final SearchSort sort;

  /// Only stores within this area; null searches everywhere.
  final Area? area;

  /// Only products reported this recently.
  final Duration? reportedWithin;

  /// What "recent" means for updates: the last week.
  static const recent = Duration(days: 7);

  /// Only these categories (any of them); empty means all.
  final Set<String> categories;

  /// Only products whose lowest price is at most this.
  final double? maxPrice;

  const ProductQuery({
    this.term = '',
    this.inStockOnly = false,
    this.requestedOnly = false,
    this.sort = SearchSort.lastUpdated,
    this.area,
    this.reportedWithin,
    this.categories = const {},
    this.maxPrice,
  });

  ProductQuery copyWith({
    String? term,
    bool? inStockOnly,
    bool? requestedOnly,
    SearchSort? sort,
    Area? Function()? area,
    Duration? Function()? reportedWithin,
    Set<String>? categories,
    double? Function()? maxPrice,
  }) => ProductQuery(
    term: term ?? this.term,
    inStockOnly: inStockOnly ?? this.inStockOnly,
    requestedOnly: requestedOnly ?? this.requestedOnly,
    sort: sort ?? this.sort,
    area: area == null ? this.area : area(),
    reportedWithin:
        reportedWithin == null ? this.reportedWithin : reportedWithin(),
    categories: categories ?? this.categories,
    maxPrice: maxPrice == null ? this.maxPrice : maxPrice(),
  );

  /// Whether anything narrows the results (the order doesn't).
  bool get isNarrowed =>
      cleanText(term).isNotEmpty ||
      inStockOnly ||
      requestedOnly ||
      reportedWithin != null ||
      categories.isNotEmpty ||
      maxPrice != null;

  @override
  bool operator ==(Object other) =>
      other is ProductQuery &&
      other.term == term &&
      other.inStockOnly == inStockOnly &&
      other.requestedOnly == requestedOnly &&
      other.sort == sort &&
      other.area == area &&
      other.reportedWithin == reportedWithin &&
      setEquals(other.categories, categories) &&
      other.maxPrice == maxPrice;

  @override
  int get hashCode => Object.hash(
    term,
    inStockOnly,
    requestedOnly,
    sort,
    area,
    reportedWithin,
    Object.hashAllUnordered(categories),
    maxPrice,
  );
}

/// A save the database refused because it would duplicate something.
class DuplicateException implements Exception {
  final String message;
  const DuplicateException(this.message);
  @override
  String toString() => message;
}

/// The user isn't allowed to edit this product directly (a claimed store's product).
class NotAllowedException implements Exception {
  const NotAllowedException();
  @override
  String toString() =>
      'This store manages its own listings. Send a suggestion instead.';
}

class ProductController {
  static const ProductController instance = ProductController._();
  static const maxPhotoBytes = 1024 * 1024; // matches the bucket's limit

  const ProductController._();

  // ---------------------------------------------------------------------------
  // Photos
  // ---------------------------------------------------------------------------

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

  // ---------------------------------------------------------------------------
  // Creating and reporting
  // ---------------------------------------------------------------------------

  /// Creates a product with its first variant at [storeId], plus a stock report
  /// when any stock info or a photo was given.
  Future<ProductListing> create({
    required ProductInput product,
    required String storeId,
    Map<String, String> options = const {},
    String? barcode,
    StockReportInput report = const StockReportInput(),
    XFile? image,
  }) async {
    final photoPath = image != null ? await uploadPhoto(image) : null;

    final Map<String, dynamic> ids;
    try {
      ids = await supabase.rpc(
        'add_product',
        params: {
          'p_name': product.name,
          'p_store_id': storeId,
          'p_brand': product.brand,
          'p_description': product.description,
          'p_category': product.category,
          'p_image_path': photoPath,
          'p_options': options,
          'p_barcode': barcode,
        },
      );
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        throw const DuplicateException(
          'That barcode is already on another product.',
        );
      }
      rethrow;
    }

    if (!report.isEmpty || photoPath != null) {
      await _insertReport(
        ids['variant_id'] as String,
        storeId,
        report,
        photoPath,
      );
    }

    return getProductListing(ids['product_id'] as String, storeId);
  }

  Future<void> reportStock({
    required String variantId,
    required String storeId,
    required StockReportInput report,
    XFile? image,
  }) async {
    final photoPath = image != null ? await uploadPhoto(image) : null;
    await _insertReport(variantId, storeId, report, photoPath);
  }

  /// Open requests for this variant (and "any variant" ones) are answered by the database.
  Future<void> _insertReport(
    String variantId,
    String storeId,
    StockReportInput report,
    String? photoPath,
  ) async {
    await supabase.from('stock_reports').insert({
      ...report.toMap(),
      'variant_id': variantId,
      'store_id': storeId,
      'photo_path': photoPath,
    });
  }

  // ---------------------------------------------------------------------------
  // Editing (every change is recorded in product_edits by the database)
  // ---------------------------------------------------------------------------

  /// False for a claimed store's product when the user isn't on that store's team.
  Future<bool> canEditDirectly(ProductListing listing) async {
    if (!listing.storeIsClaimed) return true;
    final allowed = await supabase.rpc(
      'can_edit_product',
      params: {'p_product_id': listing.productId},
    );
    return allowed == true;
  }

  Future<void> updateProduct(String productId, ProductInput details) async {
    final rows = await supabase
        .from('products')
        .update(details.toMap())
        .eq('id', productId)
        .select('id');
    if (rows.isEmpty) throw const NotAllowedException();
  }

  Future<Variant> addVariant(
    String productId,
    Map<String, String> options, {
    String? barcode,
  }) async {
    try {
      final row =
          await supabase
              .from('product_variants')
              .insert({
                'product_id': productId,
                'options': options,
                'barcode': nullIfEmpty(barcode),
              })
              .select()
              .single();
      return Variant.fromMap(row);
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        throw DuplicateException(
          e.message.contains('barcode')
              ? 'That barcode is already on another product.'
              : 'This product already has that size/flavor.',
        );
      }
      if (e.code == '42501') throw const NotAllowedException();
      rethrow;
    }
  }

  /// [changes] may include options, barcode, image_path and discontinued_at.
  Future<void> updateVariant(
    String variantId,
    Map<String, dynamic> changes,
  ) async {
    try {
      final rows = await supabase
          .from('product_variants')
          .update(changes)
          .eq('id', variantId)
          .select('id');
      if (rows.isEmpty) throw const NotAllowedException();
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        throw const DuplicateException(
          'Another size/flavor of this product already has those options or that barcode.',
        );
      }
      rethrow;
    }
  }

  /// For a claimed store's products: send the change to the store's team.
  Future<void> suggestEdit({
    required String productId,
    String? variantId,
    required Map<String, dynamic> changes,
    String? note,
  }) async {
    await supabase.from('product_suggestions').insert({
      'product_id': productId,
      'variant_id': variantId,
      'changes': changes,
      'note': nullIfEmpty(note),
    });
  }

  Future<List<ProductEdit>> history(String productId) async {
    final rows = await supabase
        .from('product_edits')
        .select('*, editor:profiles(username, display_name)')
        .eq('product_id', productId)
        .order('created_at', ascending: false)
        .limit(200);
    return rows.map(ProductEdit.fromMap).toList();
  }

  /// Puts back the values an edit replaced. This is itself logged as a new edit.
  Future<void> restore(ProductEdit edit) async {
    if (!edit.canRestore) return;
    if (edit.isVariant) {
      await updateVariant(edit.variantId!, edit.oldValues);
    } else {
      final rows = await supabase
          .from('products')
          .update(edit.oldValues)
          .eq('id', edit.productId)
          .select('id');
      if (rows.isEmpty) throw const NotAllowedException();
    }
  }

  // ---------------------------------------------------------------------------
  // Reading
  // ---------------------------------------------------------------------------

  Future<ProductListing> getProductListing(
    String productId,
    String storeId,
  ) async {
    final row =
        await supabase
            .from('product_listings')
            .select()
            .eq('product_id', productId)
            .eq('store_id', storeId)
            .single();
    return ProductListing.fromMap(row);
  }

  /// Product listings for these (productId, storeId) pairs, keyed by `productId@storeId`.
  Future<Map<String, ProductListing>> getProductListings(
    Iterable<(String, String)> pairs,
  ) async {
    final productIds = pairs.map((p) => p.$1).toSet().toList();
    if (productIds.isEmpty) return {};
    final rows = await supabase
        .from('product_listings')
        .select()
        .inFilter('product_id', productIds);
    final wanted = pairs.map((p) => '${p.$1}@${p.$2}').toSet();
    return {
      for (final listing in rows.map(ProductListing.fromMap))
        if (wanted.contains(listing.key)) listing.key: listing,
    };
  }

  /// Every variant of the product at this store, with its latest report.
  Future<List<VariantListing>> getVariants(
    String productId,
    String storeId,
  ) async {
    final rows = await supabase
        .from('listings')
        .select()
        .eq('product_id', productId)
        .eq('store_id', storeId);
    return sortVariants(rows.map(VariantListing.fromMap).toList());
  }

  /// The categories products have, A–Z.
  Future<List<String>> categories() async {
    final rows = await supabase
        .from('products')
        .select('category')
        .not('category', 'is', null)
        .isFilter('deleted_at', null)
        .limit(2000);
    final names = {
      for (final row in rows)
        if ((row['category'] as String?)?.trim() case final c?
            when c.isNotEmpty)
          c,
    };
    return names.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  }

  Future<List<ProductListing>> search(ProductQuery search) async {
    final term = cleanText(search.term);
    var query = supabase.from('product_listings').select();

    if (term.isNotEmpty) {
      final pattern = quoteFilter('%${escapeLike(term)}%');
      query = query.or(
        [
          for (final column in ['name', 'brand', 'store_name', 'store_city'])
            '$column.ilike.$pattern',
        ].join(','),
      );
    }
    if (search.inStockOnly) query = query.gt('in_stock_count', 0);
    if (search.requestedOnly) query = query.gt('open_requests', 0);
    if (search.categories.isNotEmpty) {
      query = query.inFilter('category', search.categories.toList());
    }
    if (search.maxPrice case final max?) query = query.lte('min_price', max);
    if (search.reportedWithin case final within?) {
      final since = DateTime.now().toUtc().subtract(within).toIso8601String();
      query = query.gte('reported_at', since);
    }
    // A box around the area here; the exact circle below.
    final area = search.area;
    if (area != null) {
      final box = area.centre.box(area.radiusKm);
      query = query
          .gte('store_lat', box.minLat)
          .lte('store_lat', box.maxLat)
          .gte('store_lng', box.minLng)
          .lte('store_lng', box.maxLng);
    }

    final rows = await switch (search.sort) {
      SearchSort.name => query.order('name', ascending: true),
      SearchSort.priceLow => query.order(
        'min_price',
        ascending: true,
        nullsFirst: false,
      ),
      SearchSort.priceHigh => query.order(
        'min_price',
        ascending: false,
        nullsFirst: false,
      ),
      SearchSort.lastUpdated ||
      SearchSort.nearest => query.order('last_updated', ascending: false),
      SearchSort.mostRequested => query
          .order('open_requests', ascending: false)
          .order('last_updated', ascending: false),
    }.limit(area == null ? 100 : 300);

    var listings = rows.map(ProductListing.fromMap).toList();
    if (area != null) {
      listings =
          listings
              .where(
                (l) => l.storePoint != null && area.contains(l.storePoint!),
              )
              .toList();
      if (search.sort == SearchSort.nearest) {
        double km(ProductListing l) => l.storePoint!.kmTo(area.centre);
        listings.sort((a, b) => km(a).compareTo(km(b)));
      }
    }
    return listings.take(100).toList();
  }
}
