import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:whats_in_store_app/controllers/product_controller.dart';
import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/models/product.dart';
import 'package:whats_in_store_app/models/update_request.dart';

class ProductProvider extends ChangeNotifier {
  final ProductController _controller = ProductController.instance;

  bool _isLoading = false;
  int _searchCount = 0;
  String? _error;
  List<ProductListing> _products = [];

  ProductListing? _listing;
  List<VariantListing> _variants = [];
  bool _variantsLoading = false;
  String? _selectedVariantId;
  List<UpdateRequest> _requests = [];

  bool get isLoading => _isLoading;
  String? get error => _error;
  List<ProductListing> get products => _products;

  /// The product (at a store) open on the product page.
  ProductListing? get product => _listing;

  /// Its variants at that store, each with the latest stock report.
  List<VariantListing> get variants => _variants;
  bool get variantsLoading => _variantsLoading;

  VariantListing? get selectedVariant {
    for (final v in _variants) {
      if (v.variantId == _selectedVariantId) return v;
    }
    return _variants.isEmpty ? null : _variants.first;
  }

  /// The signed-in user's open requests for this product at this store.
  List<UpdateRequest> get requests => _requests;
  UpdateRequest? get request => _requests.isEmpty ? null : _requests.first;

  /// Loads the products matching [query]. Results already on screen stay until
  /// the new ones arrive; if searches overlap, only the latest one counts.
  Future<void> fetchProducts(ProductQuery query) async {
    final search = ++_searchCount;
    _isLoading = true;
    _error = null;
    notifyListeners();
    List<ProductListing> found = [];
    String? error;
    try {
      found = await _controller.search(query);
    } catch (e) {
      debugPrint('Search failed: $e');
      error = "Couldn't load products. Check your connection and try again.";
    }
    if (search != _searchCount) return;
    _products = found;
    _error = error;
    _isLoading = false;
    notifyListeners();
  }

  /// The categories products have, for the Filters sheet.
  Future<List<String>> categories() => _controller.categories();

  /// How many products match [query] (up to 100), without changing the
  /// results on screen. For Home's "near you" counts.
  Future<int> count(ProductQuery query) async =>
      (await _controller.search(query)).length;

  void setProduct(
    ProductListing listing, {
    List<UpdateRequest> requests = const [],
    List<VariantListing> variants = const [],
  }) {
    _listing = listing;
    _variants = variants;
    _selectedVariantId = null;
    _requests = requests;
    notifyListeners();
  }

  Future<void> loadVariants() async {
    final listing = _listing;
    if (listing == null) return;
    _variantsLoading = true;
    notifyListeners();
    try {
      _variants = await _controller.getVariants(
        listing.productId,
        listing.storeId,
      );
    } finally {
      _variantsLoading = false;
      notifyListeners();
    }
  }

  void selectVariant(String variantId) {
    _selectedVariantId = variantId;
    notifyListeners();
  }

  void setRequests(List<UpdateRequest> requests) {
    _requests = requests;
    notifyListeners();
  }

  void addRequest(UpdateRequest request) {
    _requests = [request, ..._requests];
    notifyListeners();
  }

  Future<ProductListing> addProduct({
    required ProductInput product,
    required String storeId,
    Map<String, String> options = const {},
    String? barcode,
    StockReportInput report = const StockReportInput(),
    XFile? image,
  }) async {
    final listing = await _controller.create(
      product: product,
      storeId: storeId,
      options: options,
      barcode: barcode,
      report: report,
      image: image,
    );
    setProduct(listing);
    _products = [listing, ..._products];
    await loadVariants();
    return listing;
  }

  /// Reloads the open product and its variants after a change, keeping the selection.
  Future<void> refreshSelected({String? selectVariantId}) async {
    final current = _listing;
    if (current == null) return;
    final keep = selectVariantId ?? _selectedVariantId;
    final updated = await _controller.getProductListing(
      current.productId,
      current.storeId,
    );
    _listing = updated;
    final index = _products.indexWhere((p) => p.key == updated.key);
    if (index != -1) _products[index] = updated;
    await loadVariants();
    _selectedVariantId = keep;
    notifyListeners();
  }

  /// After a stock report, the user's matching requests are answered.
  void dropAnsweredRequests(String variantId) {
    _requests =
        _requests
            .where((r) => !(r.variantId == null || r.variantId == variantId))
            .toList();
    notifyListeners();
  }

  void clearProduct() {
    _listing = null;
    _variants = [];
    _selectedVariantId = null;
    _requests = [];
    notifyListeners();
  }
}
