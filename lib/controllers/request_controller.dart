import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:whats_in_store_app/controllers/auth_controller.dart';
import 'package:whats_in_store_app/controllers/product_controller.dart';
import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/models/update_request.dart';
import 'package:whats_in_store_app/models/variant.dart';

class AlreadyRequestedException implements Exception {
  const AlreadyRequestedException();
}

class RequestController {
  static const RequestController instance = RequestController._();
  static const tableName = 'requests';

  /// Answered requests stay on the home page this long.
  static const answeredWindow = Duration(days: 7);

  const RequestController._();

  /// Asks for a stock check of one variant, or any variant when [variantId] is null.
  /// Throws [AlreadyRequestedException] if the same request is already open.
  Future<UpdateRequest> createRequest(
    ProductListing listing, {
    String? variantId,
  }) async {
    try {
      final row =
          await supabase
              .from(tableName)
              .insert({
                'product_id': listing.productId,
                'store_id': listing.storeId,
                'variant_id': variantId,
              })
              .select()
              .single();
      return UpdateRequest.fromMap(row);
    } on PostgrestException catch (e) {
      if (e.code == '23505') throw const AlreadyRequestedException();
      rethrow;
    }
  }

  Future<void> cancelRequest(String requestId) async {
    await supabase
        .from(tableName)
        .update({'status': 'cancelled'})
        .eq('id', requestId)
        .eq('status', 'open');
  }

  /// The user's open requests for this product at this store.
  Future<List<UpdateRequest>> getOpenRequests(
    ProductListing listing,
    String userId,
  ) async {
    final rows = await supabase
        .from(tableName)
        .select()
        .eq('requester_id', userId)
        .eq('product_id', listing.productId)
        .eq('store_id', listing.storeId)
        .eq('status', 'open')
        .order('created_at', ascending: false);
    return rows.map(UpdateRequest.fromMap).toList();
  }

  /// Open requests plus ones answered in the last week, newest first.
  Future<List<ListingRequest>> getRequestsByUser(String userId) async {
    final since =
        DateTime.now().toUtc().subtract(answeredWindow).toIso8601String();
    final rows = await supabase
        .from(tableName)
        .select()
        .eq('requester_id', userId)
        .or('status.eq.open,and(status.eq.answered,answered_at.gte.$since)')
        .order('created_at', ascending: false);

    final requests = rows.map(UpdateRequest.fromMap).toList();
    final listings = await ProductController.instance.getProductListings(
      requests.map((r) => (r.productId, r.storeId)),
    );

    final variantIds =
        requests.map((r) => r.variantId).whereType<String>().toSet().toList();
    final variantRows =
        variantIds.isEmpty
            ? const <Map<String, dynamic>>[]
            : await supabase
                .from('product_variants')
                .select()
                .inFilter('id', variantIds);
    final variants = {
      for (final v in variantRows.map(Variant.fromMap)) v.id: v,
    };

    return [
      for (final request in requests)
        if (listings[request.listingKey] != null)
          ListingRequest(
            listing: listings[request.listingKey]!,
            request: request,
            variantLabel:
                request.variantId == null
                    ? null
                    : variants[request.variantId]?.label,
          ),
    ];
  }
}
