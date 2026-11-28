import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:whats_in_store_app/controllers/product_controller.dart';
import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/models/product.dart';
import 'package:whats_in_store_app/models/update_request.dart';

class ProductProvider extends ChangeNotifier {
  final ProductController _controller = ProductController.instance;

  bool _isLoading = false;
  String? _error;
  List<Listing> _products = [];
  Listing? _listing;
  UpdateRequest? _request;

  bool get isLoading => _isLoading;
  String? get error => _error;
  List<Listing> get products => _products;

  /// The listing open on the product page.
  Listing? get product => _listing;

  /// The signed-in user's open request for [product], if any.
  UpdateRequest? get request => _request;

  Future<void> fetchProducts(
    String searchTerm,
    SearchFilter filter,
    SearchSort sortBy,
  ) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _products = await _controller.search(searchTerm, filter, sortBy);
    } catch (e) {
      _products = [];
      _error = 'Search failed: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setProduct(Listing listing, [UpdateRequest? request]) {
    _listing = listing;
    _request = request;
    notifyListeners();
  }

  void setRequest(UpdateRequest? request) {
    _request = request;
    notifyListeners();
  }

  Future<Listing> addProduct(
    ProductInput product,
    String storeId,
    StockReportInput report,
    XFile? image,
  ) async {
    final listing = await _controller.create(product, storeId, report, image);
    _listing = listing;
    _request = null;
    _products = [listing, ..._products];
    notifyListeners();
    return listing;
  }

  Future<Listing> reportStock(
    StockReportInput report,
    XFile? image, {
    ProductInput? details,
  }) async {
    final current = _listing;
    if (current == null) throw StateError('No product selected');

    final updated = await _controller.reportStock(
      current,
      report,
      image,
      details: details,
    );
    _listing = updated;
    _request = null; // the new report answered any open request
    final index = _products.indexWhere((p) => p.key == updated.key);
    if (index != -1) _products[index] = updated;
    notifyListeners();
    return updated;
  }

  void clearProduct() {
    _listing = null;
    _request = null;
    notifyListeners();
  }
}
