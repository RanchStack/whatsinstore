import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/models/product_update_request.dart';
import 'package:whats_in_store_app/pages/product_page.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/utils/to_title_case.dart';

class ProductTile extends StatelessWidget {
  final ProductUpdateRequest productUpdateRequest;

  const ProductTile({required this.productUpdateRequest, super.key});

  @override
  Widget build(BuildContext context) {
    List<Widget> attributes = [];
    if (productUpdateRequest.product.color != null) {
      attributes.add(
        Text(
          'color: ${productUpdateRequest.product.color != null ? toTitleCase(productUpdateRequest.product.color!) : null}',
        ),
      );
    }
    if (productUpdateRequest.product.size != null) {
      attributes.add(
        Text(
          'size: ${productUpdateRequest.product.size != null ? toTitleCase(productUpdateRequest.product.size!) : null}',
        ),
      );
    }
    if (productUpdateRequest.product.flavor != null) {
      attributes.add(
        Text(
          'flavor: ${productUpdateRequest.product.flavor != null ? toTitleCase(productUpdateRequest.product.flavor!) : null}',
        ),
      );
    }

    return Consumer<ProductProvider>(
      // Add Consumer to listen for changes
      builder: (context, productProvider, child) {
        return GestureDetector(
          onTap: () async {
            if (context.mounted) {
              productProvider.setProduct(
                productUpdateRequest.product,
                productUpdateRequest.request,
              );
              Navigator.pushNamed(context, ProductPage.routeName);
            }
          },
          child: Card(
            elevation: 4.0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            child: Padding(
              padding: EdgeInsets.all(8.0),
              child: Row(
                children: [
                  Icon(Icons.image, size: 85, color: Colors.teal.shade900),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          toTitleCase(productUpdateRequest.product.name),
                          style: const TextStyle(fontSize: 18),
                        ),
                        attributes.isNotEmpty
                            ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ...attributes,
                                attributes.length == 1
                                    ? SizedBox(height: 20)
                                    : SizedBox(),
                              ],
                            )
                            : const SizedBox(height: 40),
                      ],
                    ),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      productUpdateRequest.product.isRequested
                          ? Container(
                            padding: EdgeInsets.all(1),
                            decoration: BoxDecoration(
                              color: Colors.greenAccent,
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Icon(
                              Icons.query_stats,
                              color: Colors.white,
                              size: 24,
                            ),
                          )
                          : SizedBox(height: 25),
                      SizedBox(height: 30),
                      Text(
                        'Updated: ${productUpdateRequest.product.lastUpdated.toLocal().toString().split(' ')[0]}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
