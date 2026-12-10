import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/models/update_request.dart';
import 'package:whats_in_store_app/providers/request_provider.dart';
import 'package:whats_in_store_app/theme.dart';
import 'package:whats_in_store_app/utils/dates.dart';
import 'package:whats_in_store_app/utils/options.dart';
import 'package:whats_in_store_app/widgets/card_parts.dart';
import 'package:whats_in_store_app/widgets/product_image.dart';
import 'package:whats_in_store_app/widgets/stock_pill.dart';

/// One of the user's stock check requests: a product card with the latest
/// stock for exactly what they asked about, and when they asked.
class RequestTile extends StatelessWidget {
  final ListingRequest item;
  final VoidCallback? onRequestDeleted;

  const RequestTile({required this.item, this.onRequestDeleted, super.key});

  @override
  Widget build(BuildContext context) {
    final request = item.request;
    final listing = item.listing;
    final variant = item.variant;
    final any = request.isAnyVariant;
    final what =
        (variant == null ? null : _optionName(variant)) ??
        (any && listing.variantCount > 1 ? 'Any option' : listing.brand ?? '');

    return TappableCard(
      onTap:
          () => openProduct(
            context,
            listing,
            requests: request.isOpen ? [request] : const [],
          ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(11),
            child: Row(
              children: [
                ProductImage(
                  url: variant?.imageUrl ?? listing.imageUrl,
                  size: 84,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 3,
                    children: [
                      Padding(
                        // Clear of the cancel button.
                        padding: EdgeInsets.only(
                          right: request.isOpen ? 30 : 0,
                        ),
                        child: OneLine(listing.name, style: cardBold(16)),
                      ),
                      StoreLine(
                        listing,
                        reportedAt:
                            any ? listing.reportedAt : variant?.reportedAt,
                      ),
                      // Skipped if we don't know about that exact option.
                      if (any)
                        StockAndPrice(
                          stock: StockPill.listing(listing),
                          price: listing.priceLabel,
                        )
                      else if (variant != null)
                        StockAndPrice(
                          stock: StockPill.variant(variant),
                          price:
                              variant.price == null
                                  ? null
                                  : formatPrice(variant.price!),
                        ),
                      SplitLine(
                        left: OneLine(what, style: cardMuted),
                        right: _when(request),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (request.isOpen)
            Positioned(
              top: 0,
              right: 0,
              child: IconButton(
                tooltip: 'Cancel request',
                iconSize: 20,
                icon: const Icon(Icons.close, color: AppColors.muted),
                onPressed: () async {
                  final deleted = await context
                      .read<RequestProvider>()
                      .removeRequest(item);
                  if (deleted) onRequestDeleted?.call();
                },
              ),
            ),
        ],
      ),
    );
  }

  /// "1 kg · Creamy", with the kind spelled out when a lone value is too short
  /// to make sense by itself: "Size L".
  String _optionName(VariantListing variant) {
    final options = variant.variant.options;
    if (options.length == 1 && options.values.first.length <= 3) {
      return '${optionKeyLabel(options.keys.first)} ${options.values.first}';
    }
    return variant.label;
  }

  Widget _when(UpdateRequest request) {
    final answeredAt = request.answeredAt;
    return request.isAnswered && answeredAt != null
        ? Text(
          'Answered ${timeAgo(answeredAt)}',
          style: cardMuted.copyWith(
            color: AppColors.availabilityInk,
            fontWeight: FontWeight.w700,
          ),
        )
        : Text('Asked ${timeAgo(request.createdAt)}', style: cardMuted);
  }
}
