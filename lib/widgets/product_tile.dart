import 'package:flutter/material.dart';
import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/utils/dates.dart';
import 'package:whats_in_store_app/widgets/card_parts.dart';
import 'package:whats_in_store_app/widgets/product_image.dart';
import 'package:whats_in_store_app/widgets/stock_pill.dart';

/// A product at a store as a full-width row: small photo, stock first.
class ProductTile extends StatelessWidget {
  final ProductListing listing;

  /// Whether the signed-in user is waiting for a stock check here.
  final bool requestedByMe;

  /// How far away the store is, when the person's location is known.
  final double? distanceKm;

  const ProductTile({
    required this.listing,
    this.requestedByMe = false,
    this.distanceKm,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final detail = [
      if (listing.brand ?? listing.category case final text?) text,
      if (listing.variantCount > 1) '${listing.variantCount} options',
    ].join(' · ');

    return TappableCard(
      onTap: () => openProduct(context, listing),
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
                      Expanded(
                        child: OneLine(listing.name, style: cardBold(16)),
                      ),
                      if (requestedByMe || listing.isRequested)
                        RequestedBadge(mine: requestedByMe),
                    ],
                  ),
                  StoreLine(
                    listing,
                    reportedAt: listing.reportedAt,
                    distanceKm: distanceKm,
                  ),
                  StockAndPrice(
                    stock: StockPill.listing(listing),
                    price: listing.priceLabel,
                  ),
                  // With the distance up top, the report time moves down here.
                  if (detail.isNotEmpty ||
                      (distanceKm != null && listing.reportedAt != null))
                    SplitLine(
                      left: OneLine(detail, style: cardMuted),
                      right:
                          distanceKm != null && listing.reportedAt != null
                              ? Text(
                                timeAgo(listing.reportedAt!),
                                style: cardMuted,
                              )
                              : null,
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

  /// How far away the store is, when the person's location is known.
  final double? distanceKm;

  const ProductGridTile({
    required this.listing,
    this.requestedByMe = false,
    this.distanceKm,
    super.key,
  });

  /// The card's height at [width], allowing for the reader's text size.
  static double heightFor(BuildContext context, double width) =>
      _photoHeight(width) + 22 + MediaQuery.textScalerOf(context).scale(76);

  static double _photoHeight(double width) => width * 0.77;

  @override
  Widget build(BuildContext context) {
    return TappableCard(
      onTap: () => openProduct(context, listing),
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
                      Positioned(
                        left: 8,
                        bottom: 8,
                        child: StockPill.listing(listing),
                      ),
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
                      OneLine(listing.name, style: cardBold(15)),
                      StoreName(listing),
                      if (listing.priceLabel case final price?)
                        OneLine(price, style: cardBold(15)),
                      if (distanceKm != null || listing.reportedAt != null)
                        Row(
                          children: [
                            if (distanceKm case final km?) Distance(km),
                            if (distanceKm != null &&
                                listing.reportedAt != null)
                              const Text(' · ', style: cardMuted),
                            if (listing.reportedAt case final at?)
                              Flexible(
                                child: OneLine(timeAgo(at), style: cardMuted),
                              ),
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
