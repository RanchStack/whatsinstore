import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/controllers/request_controller.dart';
import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/models/stock_level.dart';
import 'package:whats_in_store_app/models/update_request.dart';
import 'package:whats_in_store_app/pages/history_page.dart';
import 'package:whats_in_store_app/pages/stock_update_page.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/providers/request_provider.dart';
import 'package:whats_in_store_app/providers/user_provider.dart';
import 'package:whats_in_store_app/theme.dart';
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
    final textTheme = Theme.of(context).textTheme;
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
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: ProductImage(
                        url: selected?.imageUrl ?? listing.imageUrl,
                        size: 200,
                        bordered: true,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(listing.name, style: textTheme.headlineSmall),
                    if (listing.brand != null)
                      Text(
                        listing.brand!,
                        style: textTheme.titleMedium?.copyWith(
                          color: AppColors.muted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    const SizedBox(height: 12),
                    _StoreCard(listing),
                    if (provider.requests.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.tealWash,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.query_stats,
                              color: AppColors.tealDeep,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                provider.requests
                                    .map(
                                      (r) =>
                                          'Requested On: ${formatDate(r.createdAt)}${_requestLabel(r, variants)}',
                                    )
                                    .join('\n'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    if (_loadError != null) Text(_loadError!),
                    if (provider.variantsLoading && variants.isEmpty)
                      const LinearProgressIndicator(),
                    if (showChips) ...[
                      Text('Sizes & flavors', style: textTheme.titleMedium),
                      const SizedBox(height: 6),
                      VariantChips(
                        variants: variants,
                        selectedId: selected?.variantId,
                        onSelected: (v) => provider.selectVariant(v.variantId),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (selected != null) _VariantStock(selected),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed:
                          variants.isEmpty
                              ? null
                              : () => _requestStockCheck(
                                listing,
                                variants,
                                selected,
                              ),
                      icon: const Icon(Icons.campaign_outlined),
                      label: const Text('Request Stock Check'),
                    ),
                    if (listing.description != null) ...[
                      const SizedBox(height: 20),
                      Text('About', style: textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text(listing.description!),
                    ],
                  ],
                ),
              ),
    );
  }
}

class _StoreCard extends StatelessWidget {
  final ProductListing listing;

  const _StoreCard(this.listing);

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            const Icon(Icons.storefront_outlined, color: AppColors.tealDeep),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          listing.storeName,
                          style: textTheme.titleMedium,
                        ),
                      ),
                      if (listing.storeIsClaimed) ...[
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.verified,
                          size: 16,
                          color: AppColors.teal,
                        ),
                      ],
                    ],
                  ),
                  if (listing.storeAddress != null)
                    Text(
                      listing.storeAddress!,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                  Text(
                    listing.storeCity,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.muted,
                    ),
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

class _VariantStock extends StatelessWidget {
  final VariantListing variant;

  const _VariantStock(this.variant);

  static (Color, Color) _levelColors(StockLevel? level) => switch (level) {
    StockLevel.lots || StockLevel.some => (AppColors.teal, AppColors.charcoal),
    StockLevel.few => (const Color(0xFFF2D27A), AppColors.charcoal),
    StockLevel.none => (AppColors.bone, AppColors.muted),
    null => (AppColors.bone, AppColors.muted),
  };

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (bg, fg) = _levelColors(variant.stockLevel);
    final muted = textTheme.bodySmall?.copyWith(color: AppColors.muted);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    variant.stockLevel?.label ?? 'Unknown',
                    style: TextStyle(color: fg, fontWeight: FontWeight.w700),
                  ),
                ),
                const Spacer(),
                if (variant.price != null)
                  Text(
                    '\$ ${variant.price!.toStringAsFixed(2)}',
                    style: textTheme.headlineSmall,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (variant.quantity != null) Text('Quantity: ${variant.quantity}'),
            if (variant.variant.barcode != null)
              Text('Barcode: ${variant.variant.barcode}', style: muted),
            const SizedBox(height: 8),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  variant.reportedAt != null
                      ? 'Last Updated: ${timeAgo(variant.reportedAt!)}'
                      : 'Last Updated: no stock reports yet',
                  style: muted,
                ),
                if (variant.isOfficial)
                  const Chip(
                    visualDensity: VisualDensity.compact,
                    avatar: Icon(
                      Icons.verified,
                      size: 16,
                      color: AppColors.tealDeep,
                    ),
                    label: Text('From the store'),
                  ),
                if (variant.variant.isDiscontinued)
                  const Chip(
                    visualDensity: VisualDensity.compact,
                    avatar: Icon(Icons.block, size: 16),
                    label: Text('Discontinued'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
