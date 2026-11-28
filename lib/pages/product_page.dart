import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/controllers/request_controller.dart';
import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/pages/stock_update_page.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/providers/request_provider.dart';
import 'package:whats_in_store_app/providers/user_provider.dart';
import 'package:whats_in_store_app/utils/dates.dart';
import 'package:whats_in_store_app/widgets/product_image.dart';

class ProductPage extends StatefulWidget {
  const ProductPage({super.key});

  static const routeName = 'product';

  @override
  State<ProductPage> createState() => _ProductPageState();
}

class _ProductPageState extends State<ProductPage> {
  @override
  void initState() {
    super.initState();
    _loadMyRequest();
  }

  /// Arriving from search, we don't know yet whether this user has asked for a check.
  Future<void> _loadMyRequest() async {
    final products = context.read<ProductProvider>();
    final userId = context.read<UserProvider>().userId;
    final listing = products.product;
    if (listing == null || userId == null || products.request != null) return;
    try {
      final request = await RequestController.instance.getOpenRequest(
        listing,
        userId,
      );
      if (mounted && request != null) products.setRequest(request);
    } catch (_) {
      // Not critical: the request button still works and reports duplicates.
    }
  }

  Future<void> _requestStockUpdate(Listing listing) async {
    final messenger = ScaffoldMessenger.of(context);
    final products = context.read<ProductProvider>();
    String message;
    try {
      final request = await context.read<RequestProvider>().addRequest(listing);
      products.setRequest(request);
      message = 'Your request for a stock check has been sent.';
    } on AlreadyRequestedException {
      message = 'You already have a pending request for this product.';
    } catch (e) {
      message = 'Could not send request: $e';
    }
    messenger.showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 3)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final listing = context.watch<ProductProvider>().product;
    final request = context.watch<ProductProvider>().request;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Product'),
        actions: [
          IconButton(
            icon: const Icon(Icons.home),
            onPressed: () {
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Update stock',
        onPressed: () {
          if (listing != null) {
            Navigator.pushNamed(context, StockUpdatePage.routeName);
          }
        },
        child: const Icon(Icons.edit),
      ),
      body:
          listing == null
              ? const Center(child: Text('No Product Selected'))
              : SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 80),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          listing.name,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 32.0),
                        ),
                      ),
                    ),
                    Center(
                      child: ProductImage(
                        url: listing.imageUrl,
                        size: 200,
                        bordered: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    request != null
                        ? Container(
                          width: double.infinity,
                          color: Colors.greenAccent,
                          padding: const EdgeInsets.all(11.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.query_stats,
                                size: 40.0,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 16.0),
                              Text(
                                'Requested On: ${formatDate(request.createdAt)}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        )
                        : Center(
                          child: ElevatedButton(
                            onPressed: () => _requestStockUpdate(listing),
                            child: const Text('Request Stock Check'),
                          ),
                        ),
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _Detail('Store', listing.storeName),
                          _Detail('Address', listing.storeAddress),
                          _Detail('City', listing.storeCity),
                          const SizedBox(height: 10),
                          _Detail('Brand', listing.brand),
                          _Detail('Description', listing.description),
                          const SizedBox(height: 10),
                          _Detail('Size', listing.size),
                          _Detail('Color', listing.color),
                          _Detail('Flavor', listing.flavor),
                          const SizedBox(height: 10),
                          _Detail(
                            'Price',
                            listing.price != null
                                ? '\$ ${listing.price!.toStringAsFixed(2)}'
                                : null,
                          ),
                          _Detail('Stock Level', listing.stockLevel?.label),
                          _Detail('Quantity', listing.quantity?.toString()),
                          const SizedBox(height: 30),
                          Row(
                            children: [
                              const Text(
                                'Last Updated:  ',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              Text(timeAgo(listing.lastUpdated)),
                              if (listing.isOfficial) ...[
                                const SizedBox(width: 8),
                                const Chip(
                                  avatar: Icon(Icons.verified, size: 18),
                                  label: Text('From the store'),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
    );
  }
}

class _Detail extends StatelessWidget {
  final String label;
  final String? value;

  const _Detail(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label:  ',
          style: const TextStyle(fontSize: 20.0, fontWeight: FontWeight.bold),
        ),
        Expanded(
          child: Text(value ?? '', style: const TextStyle(fontSize: 20.0)),
        ),
      ],
    );
  }
}
