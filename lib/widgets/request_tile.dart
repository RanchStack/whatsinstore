import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/models/update_request.dart';
import 'package:whats_in_store_app/pages/product_page.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/providers/request_provider.dart';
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

    return GestureDetector(
      onTap: () {
        Provider.of<ProductProvider>(
          context,
          listen: false,
        ).setProduct(listing, requests: request.isOpen ? [request] : []);
        Navigator.pushNamed(context, ProductPage.routeName);
      },
      child: Card(
        elevation: 4.0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        child: Padding(
          padding: const EdgeInsets.all(2.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProductImage(url: listing.imageUrl, size: 85),
              const SizedBox(width: 8),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 14.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 6.0,
                    children: [
                      Text(listing.name, style: const TextStyle(fontSize: 18)),
                      Text(
                        listing.storeName,
                        style: const TextStyle(color: Colors.black54),
                      ),
                      if (item.variantLabel != null) Text(item.variantLabel!),
                      Text(
                        request.isAnswered && request.answeredAt != null
                            ? 'Answered ${timeAgo(request.answeredAt!)}'
                            : 'Date Requested: ${formatDate(request.createdAt)}',
                      ),
                    ],
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (request.isOpen)
                    IconButton(
                      tooltip: 'Cancel request',
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        Icons.close,
                        color: Colors.grey.shade800,
                        size: 24,
                      ),
                      onPressed: () async {
                        final deleted = await Provider.of<RequestProvider>(
                          context,
                          listen: false,
                        ).removeRequest(item);
                        if (deleted) onRequestDeleted?.call();
                      },
                    ),
                  if (request.isAnswered)
                    Padding(
                      padding: const EdgeInsets.all(7.0),
                      child: Container(
                        key: const ValueKey('answered-badge'),
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: Colors.greenAccent,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: const Icon(
                          Icons.notifications,
                          color: Colors.white,
                          size: 22,
                        ),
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
