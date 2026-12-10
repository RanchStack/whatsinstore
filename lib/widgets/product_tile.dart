import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/pages/product_page.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/theme.dart';
import 'package:whats_in_store_app/utils/dates.dart';
import 'package:whats_in_store_app/widgets/product_image.dart';
import 'package:whats_in_store_app/widgets/stock_pill.dart';

const _muted = TextStyle(fontSize: 13, height: 1.3, color: AppColors.muted);

TextStyle _bold(double size) => TextStyle(
  fontSize: size,
  height: 1.3,
  fontWeight: FontWeight.w800,
  color: AppColors.ink,
);

/// A product at a store as a full-width row: small photo, stock first.
class ProductTile extends StatelessWidget {
  final ProductListing listing;

  /// Whether the signed-in user is waiting for a stock check here.
  final bool requestedByMe;

  const ProductTile({
    required this.listing,
    this.requestedByMe = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final detail = [
      if (listing.brand ?? listing.category case final text?) text,
      if (listing.variantCount > 1) '${listing.variantCount} options',
    ].join(' · ');
    final reportedAt = listing.reportedAt;
    final ago = reportedAt == null ? null : timeAgo(reportedAt);
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;

    return _ProductCard(
      listing: listing,
      child: Padding(
        padding: const EdgeInsets.all(11),
        child: Row(
          children: [
            ProductImage(url: listing.imageUrl, size: 84),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 3,
                children: [
                  Row(
                    spacing: 8,
                    children: [
                      Expanded(child: _OneLine(listing.name, style: _bold(16))),
                      if (requestedByMe || listing.isRequested)
                        RequestedBadge(mine: requestedByMe),
                    ],
                  ),
                  if (detail.isNotEmpty) _OneLine(detail, style: _muted),
                  // The price sits at the right, or drops below the stock when
                  // there isn't room.
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        StockPill(listing),
                        if (listing.priceLabel case final price?)
                          Text(price, style: _bold(15)),
                      ],
                    ),
                  ),
                  if (largeText) ...[
                    _StoreName(listing),
                    if (ago != null) _OneLine(ago, style: _muted),
                  ] else
                    Row(
                      children: [
                        Expanded(child: _StoreName(listing)),
                        if (ago != null) ...[
                          const SizedBox(width: 8),
                          Text(ago, style: _muted),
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

/// The same listing as a card for a two-column grid: big photo on top.
class ProductGridTile extends StatelessWidget {
  final ProductListing listing;

  /// Whether the signed-in user is waiting for a stock check here.
  final bool requestedByMe;

  const ProductGridTile({
    required this.listing,
    this.requestedByMe = false,
    super.key,
  });

  /// The card's height at [width], allowing for the reader's text size.
  static double heightFor(BuildContext context, double width) =>
      _photoHeight(width) + 22 + MediaQuery.textScalerOf(context).scale(76);

  static double _photoHeight(double width) => width * 0.77;

  @override
  Widget build(BuildContext context) {
    return _ProductCard(
      listing: listing,
      child: LayoutBuilder(
        builder:
            (context, box) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: _photoHeight(box.maxWidth),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: ProductImage.fill(url: listing.imageUrl),
                      ),
                      Positioned(left: 8, bottom: 8, child: StockPill(listing)),
                      if (requestedByMe || listing.isRequested)
                        Positioned(
                          right: 8,
                          top: 8,
                          child: RequestedBadge(mine: requestedByMe),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(11, 9, 11, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      _OneLine(listing.name, style: _bold(15)),
                      if (listing.priceLabel case final price?)
                        _OneLine(price, style: _bold(15)),
                      _StoreName(listing),
                      if (listing.reportedAt case final at?)
                        _OneLine(timeAgo(at), style: _muted),
                    ],
                  ),
                ),
              ],
            ),
      ),
    );
  }
}

/// The bordered, tappable card both layouts share. Opens the product.
class _ProductCard extends StatelessWidget {
  final ProductListing listing;
  final Widget child;

  const _ProductCard({required this.listing, required this.child});

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: AppColors.line),
    ),
    child: InkWell(
      onTap: () {
        context.read<ProductProvider>().setProduct(listing);
        Navigator.pushNamed(context, ProductPage.routeName);
      },
      child: child,
    ),
  );
}

/// The store, with a tick when its owner has claimed it.
class _StoreName extends StatelessWidget {
  final ProductListing listing;

  const _StoreName(this.listing);

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Flexible(child: _OneLine(listing.storeName, style: _muted)),
      if (listing.storeIsClaimed) ...[
        const SizedBox(width: 4),
        const Icon(
          Icons.verified,
          size: 15,
          color: AppColors.primary,
          semanticLabel: 'Claimed by the store',
        ),
      ],
    ],
  );
}

class _OneLine extends StatelessWidget {
  final String text;
  final TextStyle style;

  const _OneLine(this.text, {required this.style});

  @override
  Widget build(BuildContext context) =>
      Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: style);
}
