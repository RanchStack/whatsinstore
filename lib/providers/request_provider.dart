import 'package:flutter/widgets.dart';
import 'package:whats_in_store_app/controllers/product_controller.dart';
import 'package:whats_in_store_app/controllers/request_controller.dart';
import 'package:whats_in_store_app/models/product.dart';
import 'package:whats_in_store_app/models/product_update_request.dart';
import 'package:whats_in_store_app/models/update_request.dart';

class RequestProvider extends ChangeNotifier {
  final _requestController = RequestController.instance;
  final _productController = ProductController.instance;

  UpdateRequest? _userRequest;
  List<ProductUpdateRequest> _userRequests = [];

  List<ProductUpdateRequest> get userRequests => _userRequests;
  UpdateRequest? get userRequest => _userRequest;

  Future<void> fetchUserRequests(String userId) async {
    _userRequests = await RequestController.instance.getRequestsByUser(userId);
    notifyListeners();
  }

  Future<void> addRequest(Product product, String userId) async {
    final newRequest = await _requestController.createRequest(product.id!, userId);

    ProductUpdateRequest newProductUpdateRequest = ProductUpdateRequest(
      product: product,
      request: newRequest,
    );

    _userRequest = newRequest;
    _userRequests.add(newProductUpdateRequest);
    notifyListeners();
  }

  Future<bool> removeRequest(ProductUpdateRequest request) async {
    final productId = request.product.id!;
    bool wasDeleted = await _requestController.deleteRequest(
      productId,
      request.request!.id!,
    );

    if (wasDeleted) {
      _userRequests.removeWhere(
        (req) => req.request!.id == request.request!.id,
      );

      bool hasOtherRequests = await _requestController.hasRequest(productId);
      await _productController.isRequestedUpdate(productId, hasOtherRequests);

      notifyListeners();
    }
    return wasDeleted;
  }

  void updateProductInRequests(Product product) {
    for (int i = 0; i < _userRequests.length; i++) {
      if (_userRequests[i].product.id == product.id) {
        _userRequests[i] = ProductUpdateRequest(
          product: product,
          request: _userRequests[i].request,
        );
      }
    }
    notifyListeners();
  }
}
