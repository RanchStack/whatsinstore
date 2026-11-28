import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/controllers/request_controller.dart';
import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/models/update_request.dart';
import 'package:whats_in_store_app/pages/history_page.dart';
import 'package:whats_in_store_app/pages/stock_update_page.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/providers/request_provider.dart';
import 'package:whats_in_store_app/providers/user_provider.dart';
import 'package:whats_in_store_app/utils/dates.dart';
import 'package:whats_in_store_app/widgets/product_image.dart';
import 'package:whats_in_store_app/widgets/variant_chips.dart';

class ProductPage extends StatefulWidget {
  const ProductPage({super.key});

  static const routeName = 'product';

  @override
  State<ProductPage> createState() => _ProductPageState();
}

class _ProductPageState extends State<ProductPage> {
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final products = context.read<ProductProvider>();
    final userId = context.read<UserProvider>().userId;
    final listing = products.product;
    if (listing == null) return;

    try {
      if (products.variants.isEmpty) await products.loadVariants();
    } catch (e) {
      if (mounted)
        setState(() => _loadError = 'Could not load sizes/flavors: $e');
    }

    if (userId == null || products.requests.isNotEmpty) return;
    try {
      final requests = await RequestController.instance.getOpenRequests(
        listing,
        userId,
      );
      if (mounted && requests.isNotEmpty) products.setRequests(requests);
    } catch (_) {
      // Not critical: the request button still works and reports duplicates.
    }
  }

  /// With several variants, ask whether this one or any will do.
  Future<void> _requestStockCheck(
    ProductListing listing,
    List<VariantListing> variants,
    VariantListing? selected,
  ) async {
    String? variantId;
    String? variantLabel;
    if (variants.length > 1 && selected != null) {
      final choice = await showDialog<String>(
        context: context,
        builder:
            (context) => SimpleDialog(
              title: const Text('Check stock for'),
              children: [
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(context, 'one'),
                  child: Text('Just ${selected.label}'),
                ),
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(context, 'any'),
                  child: const Text('Any size/flavor'),
                ),
              ],
            ),
      );
      if (choice == null) return;
      if (choice == 'one') {
        variantId = selected.variantId;
        variantLabel = selected.label;
      }
    } else if (selected != null && !selected.variant.isPlain) {
      variantId = selected.variantId;
      variantLabel = selected.label;
    }

    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final products = context.read<ProductProvider>();
    String message;
    try {
      final request = await context.read<RequestProvider>().addRequest(
        listing,
        variantId: variantId,
        variantLabel: variantLabel,
      );
      products.addRequest(request);
      message = 'Your request for a stock check has been sent.';
    } on AlreadyRequestedException {
      message = 'You already have a pending request for this.';
    } catch (e) {
      message = 'Could not send request: $e';
    }
    messenger.showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 3)),
    );
  }

  String _requestLabel(UpdateRequest request, List<VariantListing> variants) {
    if (request.variantId == null) {
      return variants.length > 1 ? ' (any size/flavor)' : '';
    }
    final match = variants.where((v) => v.variantId == request.variantId);
    return match.isEmpty ? '' : ' (${match.first.label})';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductProvider>();
    final listing = provider.product;
    final variants = provider.variants;
    final selected = provider.selectedVariant;
    final showChips =
        variants.length > 1 ||
        (variants.length == 1 && !variants.first.variant.isPlain);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Product'),
        actions: [
          if (listing != null)
            IconButton(
              tooltip: 'History',
              icon: const Icon(Icons.history),
              onPressed:
                  () => Navigator.pushNamed(context, HistoryPage.routeName),
            ),
          IconButton(
            icon: const Icon(Icons.home),
            onPressed: () {
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
          ),
        ],
      ),
      floatingActionButton:
          listing == null
              ? null
              : FloatingActionButton(
                tooltip: 'Update stock',
                onPressed:
                    variants.isEmpty
                        ? null
                        : () => Navigator.pushNamed(
                          context,
                          StockUpdatePage.routeName,
                        ),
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
                        url: selected?.imageUrl ?? listing.imageUrl,
                        size: 200,
                        bordered: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (provider.requests.isNotEmpty)
                      Container(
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
                            Flexible(
                              child: Text(
                                provider.requests
                                    .map(
                                      (r) =>
                                          'Requested On: ${formatDate(r.createdAt)}${_requestLabel(r, variants)}',
                                    )
                                    .join('\n'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: ElevatedButton(
                          onPressed:
                              variants.isEmpty
                                  ? null
                                  : () => _requestStockCheck(
                                    listing,
                                    variants,
                                    selected,
                                  ),
                          child: const Text('Request Stock Check'),
                        ),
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
                          const SizedBox(height: 16),
                          if (_loadError != null) Text(_loadError!),
                          if (provider.variantsLoading && variants.isEmpty)
                            const LinearProgressIndicator(),
                          if (showChips) ...[
                            Text(
                              'Sizes & flavors',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            VariantChips(
                              variants: variants,
                              selectedId: selected?.variantId,
                              onSelected:
                                  (v) => provider.selectVariant(v.variantId),
                            ),
                            const SizedBox(height: 10),
                          ],
                          if (selected != null) _VariantStock(selected),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
    );
  }
}

class _VariantStock extends StatelessWidget {
  final VariantListing variant;

  const _VariantStock(this.variant);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (variant.variant.isDiscontinued)
          const Chip(
            avatar: Icon(Icons.block, size: 18),
            label: Text('Discontinued'),
          ),
        _Detail(
          'Price',
          variant.price != null
              ? '\$ ${variant.price!.toStringAsFixed(2)}'
              : null,
        ),
        _Detail('Stock Level', variant.stockLevel?.label),
        _Detail('Quantity', variant.quantity?.toString()),
        if (variant.variant.barcode != null)
          _Detail('Barcode', variant.variant.barcode),
        const SizedBox(height: 30),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            const Text(
              'Last Updated:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(
              variant.reportedAt != null
                  ? timeAgo(variant.reportedAt!)
                  : 'no stock reports yet',
            ),
            if (variant.isOfficial)
              const Chip(
                avatar: Icon(Icons.verified, size: 18),
                label: Text('From the store'),
              ),
          ],
        ),
      ],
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
