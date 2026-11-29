import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/models/update_request.dart';
import 'package:whats_in_store_app/pages/product_page.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/providers/request_provider.dart';
import 'package:whats_in_store_app/theme.dart';
import 'package:whats_in_store_app/utils/dates.dart';
import 'package:whats_in_store_app/widgets/product_image.dart';

class RequestTile extends StatelessWidget {
  final ListingRequest item;
  final VoidCallback? onRequestDeleted;

  const RequestTile({required this.item, this.onRequestDeleted, super.key});

  @override
  Widget build(BuildContext context) {
    final request = item.request;
    final listing = item.listing;
    final textTheme = Theme.of(context).textTheme;
    final muted = textTheme.bodySmall?.copyWith(color: AppColors.muted);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Provider.of<ProductProvider>(
            context,
            listen: false,
          ).setProduct(listing, requests: request.isOpen ? [request] : []);
          Navigator.pushNamed(context, ProductPage.routeName);
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 4, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProductImage(url: listing.imageUrl, size: 64),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(listing.name, style: textTheme.titleMedium),
                    Text(listing.storeName, style: muted),
                    if (item.variantLabel != null)
                      Text(item.variantLabel!, style: textTheme.bodyMedium),
                    const SizedBox(height: 2),
                    Text(
                      request.isAnswered && request.answeredAt != null
                          ? 'Answered ${timeAgo(request.answeredAt!)}'
                          : 'Date Requested: ${formatDate(request.createdAt)}',
                      style:
                          request.isAnswered
                              ? textTheme.bodySmall?.copyWith(
                                color: AppColors.availabilityInk,
                                fontWeight: FontWeight.w600,
                              )
                              : muted,
                    ),
                  ],
                ),
              ),
              if (request.isOpen)
                IconButton(
                  tooltip: 'Cancel request',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close, color: AppColors.muted),
                  onPressed: () async {
                    final deleted = await Provider.of<RequestProvider>(
                      context,
                      listen: false,
                    ).removeRequest(item);
                    if (deleted) onRequestDeleted?.call();
                  },
                ),
              if (request.isAnswered)
                const Padding(
                  padding: EdgeInsets.all(8),
                  child: AppBadge(
                    key: ValueKey('answered-badge'),
                    icon: Icons.notifications,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
