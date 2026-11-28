import 'package:flutter/widgets.dart';
import 'package:whats_in_store_app/controllers/request_controller.dart';
import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/models/update_request.dart';

class RequestProvider extends ChangeNotifier {
  final _requestController = RequestController.instance;

  List<ListingRequest> _userRequests = [];

  List<ListingRequest> get userRequests => _userRequests;

  Future<void> fetchUserRequests(String userId) async {
    _userRequests = await _requestController.getRequestsByUser(userId);
    notifyListeners();
  }

  /// Throws [AlreadyRequestedException] if there's already an open request.
  Future<UpdateRequest> addRequest(Listing listing) async {
    final request = await _requestController.createRequest(listing);
    _userRequests = [
      ListingRequest(listing: listing, request: request),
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

  /// Refresh after this user posted a stock report: their open requests for that
  /// listing are now answered.
  Future<void> refresh(String userId) => fetchUserRequests(userId);
}
