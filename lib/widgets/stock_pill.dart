import 'package:flutter/material.dart';
import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/models/stock_level.dart';
import 'package:whats_in_store_app/theme.dart';

/// Background and text colour for a stock level (null = unknown).
(Color, Color) stockColors(StockLevel? level) => switch (level) {
  StockLevel.lots => (AppColors.availability, AppColors.ink),
  StockLevel.some => (AppColors.availabilityWash, AppColors.availabilityInk),
  StockLevel.few => (AppColors.roseWash, AppColors.roseInk),
  // The darker rose, so small white text is readable.
  StockLevel.none => (AppColors.roseInk, Colors.white),
  null => (AppColors.surface, AppColors.muted),
};

/// How much is left at a store, for cards.
class StockPill extends StatelessWidget {
  final StockLevel? level;
  final bool inStock;
  final bool hasReport;

  /// Across all of a product's variants.
  StockPill.listing(ProductListing listing, {super.key})
    : level = listing.topStockLevel,
      inStock = listing.inStockCount > 0,
      hasReport = listing.reportedAt != null;

  /// For one size or flavor.
  StockPill.variant(VariantListing variant, {super.key})
    : level = variant.stockLevel,
      inStock = false,
      hasReport = variant.hasReport;

  @override
  Widget build(BuildContext context) {
    final (label, colors) = switch (level) {
      StockLevel.lots => ('Lots', stockColors(level)),
      StockLevel.some => ('Some', stockColors(level)),
      StockLevel.few => ('Few left', stockColors(level)),
      StockLevel.none => ('Sold out', stockColors(level)),
      null when inStock => ('In stock', stockColors(StockLevel.some)),
      null when !hasReport => ('No reports yet', stockColors(null)),
      null => ('Stock unknown', stockColors(null)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: colors.$1,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: TextStyle(
          color: colors.$2,
          fontSize: 12,
          height: 1.35,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// Someone is waiting for a stock check here: a magnifying glass, green when
/// it's the signed-in user's own request and yellow when it's someone else's.
class RequestedBadge extends StatelessWidget {
  final bool mine;

  const RequestedBadge({required this.mine, super.key});

  @override
  Widget build(BuildContext context) => Tooltip(
    message: mine ? 'You asked for a stock check' : 'Stock check requested',
    child: AppBadge(
      icon: Icons.query_stats,
      color: mine ? AppColors.availability : AppColors.discovery,
    ),
  );
}
