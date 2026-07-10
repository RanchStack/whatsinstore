import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:whats_in_store_app/controllers/product_controller.dart';
import 'package:whats_in_store_app/controllers/request_controller.dart';
import 'package:whats_in_store_app/models/product.dart';
import 'package:whats_in_store_app/models/product_update_request.dart';
import 'package:whats_in_store_app/models/update_request.dart';

class ProductProvider extends ChangeNotifier {
  bool _isLoading = false;
  final ProductController _controller = ProductController.instance;

  List<ProductUpdateRequest> _products = [];
  ProductUpdateRequest? _productUpdateRequest;

  bool get isLoading => _isLoading;
  List<ProductUpdateRequest> get products => _products;
  Product? get product => _productUpdateRequest?.product;
  UpdateRequest? get request => _productUpdateRequest?.request;
  ProductUpdateRequest? get productUpdateRequest => _productUpdateRequest;

  Future<void> fetchProducts(
    String searchTerm,
    String filter,
    String sortBy,
  ) async {
    _isLoading = true;
    _products = await _controller.getByPartialSearch(
      searchTerm,
      filter,
      sortBy,
    );
    _isLoading = false;
    notifyListeners();
  }

  void setProduct(Product product, [UpdateRequest? request]) {
    _productUpdateRequest = ProductUpdateRequest(
      product: product,
      request: request,
    );

    notifyListeners();
  }

  Future<void> addProduct(Product product, XFile? imageFile) async {
    final newProduct = await _controller.insert(product, imageFile);
    final newProductUpdateRequest = ProductUpdateRequest(
      product: newProduct,
      request: null,
    );

    _productUpdateRequest = newProductUpdateRequest;
    _products.add(newProductUpdateRequest);

    notifyListeners();
  }

  Future<void> updateProduct(Product product, XFile? imageFile) async {
    Product updatedProduct = await _controller.update(product, imageFile);

    final getLatestRequest = await RequestController.instance.getLatestRequest(product.id!);

    final newProductUpdateRequest = ProductUpdateRequest(
      product: updatedProduct,
      request: getLatestRequest,
    );

    final index = _products.indexWhere(
      (p) => p.product.id == updatedProduct.id,
    );
    if (index != -1) {
      _products[index] = newProductUpdateRequest;
      if (_products[index].request != null) {
        _products[index].request!.isActive = false;
      }
    }

    _productUpdateRequest = newProductUpdateRequest;

    notifyListeners();
  }

  void clearProduct() {
    _productUpdateRequest = null;
    notifyListeners();
  }
}
