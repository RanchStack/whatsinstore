import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/models/product_update_request.dart';
import 'package:whats_in_store_app/pages/product_page.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/providers/request_provider.dart';
import 'package:whats_in_store_app/utils/to_title_case.dart';

class RequestTile extends StatelessWidget {
  final ProductUpdateRequest product;
  final VoidCallback? onRequestDeleted;

  const RequestTile({required this.product, this.onRequestDeleted, super.key});

  void _navigateToProduct(BuildContext context, ProductUpdateRequest product) {
    Provider.of<ProductProvider>(
      context,
      listen: false,
    ).setProduct(product.product, product.request);
    Navigator.pushNamed(context, ProductPage.routeName);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        _navigateToProduct(context, product);
      },
      child: Card(
        elevation: 4.0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        child: Padding(
          padding: EdgeInsets.all(2.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.image, size: 85, color: Colors.teal.shade900),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(top: 14.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 6.0,
                        children: [
                          Text(
                            toTitleCase(product.product.name),
                            style: const TextStyle(fontSize: 18),
                          ),
                          Text(
                            'Date Requested: ${product.request!.createdDate.toString().split(' ')[0]}',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      Icons.close,
                      color: Colors.grey.shade800,
                      size: 24,
                    ),
                    onPressed: () async {
                      final requestProvider = Provider.of<RequestProvider>(
                        context,
                        listen: false,
                      );
                      final deleted = await requestProvider.removeRequest(
                        product,
                      );
                      if (deleted) onRequestDeleted?.call();
                    },
                  ),
                  SizedBox(height: 3),
                  product.product.lastUpdated.isAfter(
                        product.request!.createdDate,
                      )
                      ? Padding(
                        padding: EdgeInsets.all(7.0),
                        child: Container(
                          padding: EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: Colors.greenAccent,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Icon(
                            Icons.notifications,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      )
                      : SizedBox(),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
