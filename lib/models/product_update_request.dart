import 'package:whats_in_store_app/models/product.dart';
import 'package:whats_in_store_app/models/update_request.dart';

class ProductUpdateRequest {
  final Product product;
  final UpdateRequest? request;

  ProductUpdateRequest({required this.product, this.request});
}
