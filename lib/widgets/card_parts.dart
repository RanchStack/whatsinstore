import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/models/update_request.dart';
import 'package:whats_in_store_app/pages/product_page.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/theme.dart';
import 'package:whats_in_store_app/utils/dates.dart';
import 'package:whats_in_store_app/utils/geo.dart';

// Pieces shared by the product cards on the browse page and the stock check
// requests on the home page, so the two always look alike.

const cardMuted = TextStyle(fontSize: 13, height: 1.3, color: AppColors.muted);

TextStyle cardBold(double size) => TextStyle(
  fontSize: size,
  height: 1.3,
  fontWeight: FontWeight.w800,
  color: AppColors.ink,
);

/// Whether the reader's text size is too big for two things on one line.
bool isLargeText(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(1) > 1.3;

void openProduct(
  BuildContext context,
  ProductListing listing, {
  List<UpdateRequest> requests = const [],
}) {
  context.read<ProductProvider>().setProduct(listing, requests: requests);
  Navigator.pushNamed(context, ProductPage.routeName);
}

class TappableCard extends StatelessWidget {
  final VoidCallback onTap;
  final Widget child;

  const TappableCard({required this.onTap, required this.child, super.key});

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: AppColors.line),
    ),
    child: InkWell(onTap: onTap, child: child),
  );
}

/// The store, with a tick when its owner has claimed it.
class StoreName extends StatelessWidget {
  final ProductListing listing;

  const StoreName(this.listing, {super.key});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Flexible(child: OneLine(listing.storeName, style: cardMuted)),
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

/// The store, with how far away it is at the right when that's known, else
/// how long ago its stock was last reported.
class StoreLine extends StatelessWidget {
  final ProductListing listing;
  final DateTime? reportedAt;
  final double? distanceKm;

  const StoreLine(
    this.listing, {
    required this.reportedAt,
    this.distanceKm,
    super.key,
  });

  @override
  Widget build(BuildContext context) => SplitLine(
    left: StoreName(listing),
    right:
        distanceKm != null
            ? Distance(distanceKm!)
            : reportedAt == null
            ? null
            : Text(timeAgo(reportedAt!), style: cardMuted),
  );
}

/// "8.9 km" with a pin.
class Distance extends StatelessWidget {
  final double km;

  const Distance(this.km, {super.key});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 2,
    children: [
      const Icon(Icons.location_on, size: 15, color: AppColors.primary),
      Text(
        formatDistance(km),
        style: cardMuted.copyWith(
          color: AppColors.ink,
          fontWeight: FontWeight.w700,
        ),
      ),
    ],
  );
}

/// [left] fills the line and [right] sits at its end, or below it when the
/// text is large.
class SplitLine extends StatelessWidget {
  final Widget left;
  final Widget? right;

  const SplitLine({required this.left, this.right, super.key});

  @override
  Widget build(BuildContext context) {
    final right = this.right;
    if (right == null) return left;
    if (isLargeText(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 3,
        children: [left, right],
      );
    }
    return Row(
      children: [Expanded(child: left), const SizedBox(width: 8), right],
    );
  }
}

/// How much is left, with the price at the right, or below when there isn't
/// room for both.
class StockAndPrice extends StatelessWidget {
  final Widget stock;
  final String? price;

  const StockAndPrice({required this.stock, required this.price, super.key});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      runSpacing: 4,
      children: [
        stock,
        if (price case final price?) Text(price, style: cardBold(15)),
      ],
    ),
  );
}

class OneLine extends StatelessWidget {
  final String text;
  final TextStyle style;

  const OneLine(this.text, {required this.style, super.key});

  @override
  Widget build(BuildContext context) =>
      Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: style);
}
