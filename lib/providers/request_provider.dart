import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:whats_in_store_app/controllers/request_controller.dart';
import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/models/update_request.dart';

class RequestProvider extends ChangeNotifier {
  final _requestController = RequestController.instance;

  List<ListingRequest> _userRequests = [];

  List<ListingRequest> get userRequests => _userRequests;

  /// When the person last looked at their requests (the Requests tab).
  DateTime? _seenAt;
  static const _kSeenAt = 'requests_seen_at';

  /// Answers that came in since the person last looked: the Requests badge.
  int get unseenAnswers =>
      userRequests
          .where(
            (r) =>
                r.request.isAnswered &&
                r.request.answeredAt != null &&
                (_seenAt == null || r.request.answeredAt!.isAfter(_seenAt!)),
          )
          .length;

  Future<void> loadSeen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ms = prefs.getInt(_kSeenAt);
      _seenAt = ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
      notifyListeners();
    } catch (_) {}
  }

  /// The person has looked at their requests: clears the badge.
  Future<void> markSeen() async {
    _seenAt = DateTime.now();
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kSeenAt, _seenAt!.millisecondsSinceEpoch);
    } catch (_) {}
  }

  Future<void> fetchUserRequests(String userId) async {
    _userRequests = await _requestController.getRequestsByUser(userId);
    notifyListeners();
  }

  /// Throws [AlreadyRequestedException] if the same request is already open.
  Future<UpdateRequest> addRequest(
    ProductListing listing, {
    VariantListing? variant,
  }) async {
    final request = await _requestController.createRequest(
      listing,
      variantId: variant?.variantId,
    );
    _userRequests = [
      ListingRequest(listing: listing, request: request, variant: variant),
      ..._userRequests,
    ];
    notifyListeners();
    return request;
  }

  /// Cancels an open request. Answered ones fall off the list after a week.
  Future<bool> removeRequest(ListingRequest item) async {
    if (!item.request.isOpen) return false;
    await _requestController.cancelRequest(item.request.id);
    _userRequests =
        _userRequests.where((r) => r.request.id != item.request.id).toList();
    notifyListeners();
    return true;
  }

  Future<void> refresh(String userId) => fetchUserRequests(userId);
}
