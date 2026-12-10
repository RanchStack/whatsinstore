import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/pages/product_page.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/theme.dart';
import 'package:whats_in_store_app/utils/dates.dart';
import 'package:whats_in_store_app/widgets/product_image.dart';

class ProductTile extends StatelessWidget {
  final ProductListing listing;

  const ProductTile({required this.listing, super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = textTheme.bodySmall?.copyWith(color: AppColors.muted);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          context.read<ProductProvider>().setProduct(listing);
          Navigator.pushNamed(context, ProductPage.routeName);
        },
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProductImage(url: listing.imageUrl, size: 72),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(listing.name, style: textTheme.titleMedium),
                    if (listing.brand != null)
                      Text(listing.brand!, style: textTheme.bodyMedium),
                    Text(
                      '${listing.storeName}, ${listing.storeCity}',
                      style: muted,
                    ),
                    if (listing.variantCount > 1)
                      Text(
                        '${listing.variantCount} sizes/flavors',
                        style: muted,
                      ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (listing.isRequested)
                    const AppBadge(
                      key: ValueKey('requested-badge'),
                      icon: Icons.query_stats,
                    )
                  else
                    const SizedBox(height: 24),
                  const SizedBox(height: 24),
                  Text(
                    'Updated: ${formatDate(listing.lastUpdated)}',
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
