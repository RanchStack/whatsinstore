import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/pages/product_page.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/utils/dates.dart';
import 'package:whats_in_store_app/widgets/product_image.dart';

class ProductTile extends StatelessWidget {
  final Listing listing;

  const ProductTile({required this.listing, super.key});

  @override
  Widget build(BuildContext context) {
    final attributes = <Widget>[
      if (listing.color != null) Text('color: ${listing.color}'),
      if (listing.size != null) Text('size: ${listing.size}'),
      if (listing.flavor != null) Text('flavor: ${listing.flavor}'),
    ];

    return GestureDetector(
      onTap: () {
        context.read<ProductProvider>().setProduct(listing);
        Navigator.pushNamed(context, ProductPage.routeName);
      },
      child: Card(
        elevation: 4.0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Row(
            children: [
              ProductImage(url: listing.imageUrl, size: 85),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(listing.name, style: const TextStyle(fontSize: 18)),
                    Text(
                      '${listing.storeName}, ${listing.storeCity}',
                      style: const TextStyle(color: Colors.black54),
                    ),
                    ...attributes,
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  listing.isRequested
                      ? Container(
                        key: const ValueKey('requested-badge'),
                        padding: const EdgeInsets.all(1),
                        decoration: BoxDecoration(
                          color: Colors.greenAccent,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: const Icon(
                          Icons.query_stats,
                          color: Colors.white,
                          size: 24,
                        ),
                      )
                      : const SizedBox(height: 25),
                  const SizedBox(height: 30),
                  Text(
                    'Updated: ${formatDate(listing.lastUpdated)}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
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
