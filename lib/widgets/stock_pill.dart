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

/// How much of a product is left at a store, for product cards.
class StockPill extends StatelessWidget {
  final ProductListing listing;

  const StockPill(this.listing, {super.key});

  @override
  Widget build(BuildContext context) {
    final level = listing.topStockLevel;
    final (label, colors) = switch (level) {
      StockLevel.lots => ('Lots', stockColors(level)),
      StockLevel.some => ('Some', stockColors(level)),
      StockLevel.few => ('Few left', stockColors(level)),
      StockLevel.none => ('Sold out', stockColors(level)),
      null when listing.inStockCount > 0 => (
        'In stock',
        stockColors(StockLevel.some),
      ),
      null when listing.reportedAt == null => (
        'No reports yet',
        stockColors(null),
      ),
      null => ('Stock unknown', stockColors(null)),
    };
    return CardPill(label, background: colors.$1, color: colors.$2);
  }
}

/// "2 asking": people waiting for someone to check the shelf.
class AskingPill extends StatelessWidget {
  final int count;

  /// Solid yellow, to stand out over a photo.
  final bool solid;

  const AskingPill(this.count, {this.solid = false, super.key});

  @override
  Widget build(BuildContext context) => CardPill(
    '$count asking',
    background: solid ? AppColors.discovery : AppColors.discoveryWash,
    color: AppColors.ink,
  );
}

class CardPill extends StatelessWidget {
  final String label;
  final Color background;
  final Color color;

  const CardPill(
    this.label, {
    required this.background,
    required this.color,
    super.key,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      maxLines: 1,
      style: TextStyle(
        color: color,
        fontSize: 12,
        height: 1.35,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}
