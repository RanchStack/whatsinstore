import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/controllers/request_controller.dart';
import 'package:whats_in_store_app/models/product.dart';
import 'package:whats_in_store_app/pages/home_page.dart';
import 'package:whats_in_store_app/pages/stock_update_page.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/providers/request_provider.dart';
import 'package:whats_in_store_app/providers/user_provider.dart';
import 'package:whats_in_store_app/utils/to_title_case.dart';

class ProductPage extends StatelessWidget {
  const ProductPage({super.key});

  static const routeName = 'product';

  requestStockUpdate(
    BuildContext context,
    RequestProvider requestProvider,
    Product product,
    UserProvider userProvider,
  ) async {
    final controller = RequestController.instance;
    String requestMessage =
        'You already have a pending request for this product.';

    String userId = userProvider.userId!;

    bool userHasRequest = await controller.userHasRequest(product.id!, userId);

    if (userHasRequest == false) {
      if (context.mounted) {
        Provider.of<RequestProvider>(
          context,
          listen: false,
        ).addRequest(product, userId);

        final request = context.read<RequestProvider>().userRequest;
        product.isRequested = true;
        context.read<ProductProvider>().setProduct(product, request);
      }
      requestMessage = 'Your request for stock update has been submitted.';
    }

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(requestMessage), duration: Duration(seconds: 3)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final requestProvider = Provider.of<RequestProvider>(
      context,
      listen: false,
    );
    final userProvider = Provider.of<UserProvider>(context, listen: false);

    final product = context.watch<ProductProvider>().product;
    final request = context.watch<ProductProvider>().request;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Product Page'),
        actions: [
          IconButton(
            icon: const Icon(Icons.home),
            onPressed: () {
              Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (context) => const HomePage()));
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          if (product != null) {
            Navigator.pushNamed(
              context,
              StockUpdatePage.routeName,
              arguments: product,
            );
          } else {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text('No product selected.')));
          }
        },
        child: const Icon(Icons.edit),
      ),
      body:
          product == null
              ? Center(child: Text('No Product Selected'))
              : SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Text(
                        toTitleCase(product.name),
                        style: TextStyle(fontSize: 32.0),
                      ),
                    ),
                    Center(
                      child:
                          product.image != null
                              ? Container(
                                width: 200.0,
                                height: 200.0,
                                decoration: BoxDecoration(
                                  shape: BoxShape.rectangle,
                                  borderRadius: BorderRadius.circular(16.0),
                                  image: DecorationImage(
                                    image: NetworkImage(product.image!),
                                    fit: BoxFit.cover,
                                  ),
                                  border: Border.all(
                                    color: Colors.teal.shade900,
                                    width: 4.0,
                                  ),
                                ),
                              )
                              : Icon(
                                Icons.image,
                                size: 200,
                                color: Colors.teal.shade900,
                              ),
                    ),
                    Center(
                      child:
                          request != null
                              ? Column(
                                children: [
                                  Container(
                                    width: double.infinity,
                                    color: Colors.greenAccent,
                                    padding: EdgeInsets.all(11.0),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.query_stats,
                                          size: 40.0,
                                          color: Colors.white,
                                        ),
                                        SizedBox(width: 16.0),
                                        Text(
                                          'Requested On: ${request.createdDate.toString().split(' ')[0]}',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                        ),
                                        SizedBox(width: 16.0),
                                        IconButton(
                                          onPressed: () async {
                                            await requestStockUpdate(
                                              context,
                                              requestProvider,
                                              product,
                                              userProvider,
                                            );
                                          },
                                          icon: Icon(Icons.add_alert),
                                          color: Colors.white,
                                          iconSize: 34.0,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              )
                              : Column(
                                children: [
                                  SizedBox(height: 12),
                                  ElevatedButton(
                                    onPressed: () async {
                                      await requestStockUpdate(
                                        context,
                                        requestProvider,
                                        product,
                                        userProvider,
                                      );
                                    },
                                    child: const Text('Request Stock Update'),
                                  ),
                                  SizedBox(height: 12),
                                ],
                              ),
                    ),
                    Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Store:  ',
                                style: TextStyle(
                                  fontSize: 20.0,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  toTitleCase(product.store),
                                  style: TextStyle(fontSize: 20.0),
                                  softWrap: true,
                                  overflow: TextOverflow.visible,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              Text(
                                'City:  ',
                                style: TextStyle(
                                  fontSize: 20.0,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                toTitleCase(product.city),
                                style: TextStyle(fontSize: 20.0),
                              ),
                            ],
                          ),
                          SizedBox(height: 10),
                          Row(
                            children: [
                              Text(
                                'Brand:  ',
                                style: TextStyle(
                                  fontSize: 20.0,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                product.brand != null
                                    ? toTitleCase(product.brand!)
                                    : '',
                                style: TextStyle(fontSize: 20.0),
                              ),
                            ],
                          ),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Description: ',
                                style: TextStyle(
                                  fontSize: 20.0,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  product.description != null
                                      ? product.description!
                                      : '',
                                  style: TextStyle(fontSize: 20.0),
                                  softWrap: true,
                                  overflow: TextOverflow.visible,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 10),
                          Row(
                            children: [
                              Text(
                                'Size:  ',
                                style: TextStyle(
                                  fontSize: 20.0,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                product.size != null
                                    ? toTitleCase(product.size!)
                                    : '',
                                style: TextStyle(fontSize: 20.0),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              Text(
                                'Color:  ',
                                style: TextStyle(
                                  fontSize: 20.0,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                product.color != null
                                    ? toTitleCase(product.color!)
                                    : '',
                                style: TextStyle(fontSize: 20.0),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              Text(
                                'Flavor:  ',
                                style: TextStyle(
                                  fontSize: 20.0,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                product.flavor != null
                                    ? toTitleCase(product.flavor!)
                                    : '',
                                style: TextStyle(fontSize: 20.0),
                              ),
                            ],
                          ),
                          SizedBox(height: 10),
                          Row(
                            children: [
                              Text(
                                'Price:  ',
                                style: TextStyle(
                                  fontSize: 20.0,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                product.price != null
                                    ? '\$ ${product.price!.toStringAsFixed(2)}'
                                    : '',
                                style: TextStyle(fontSize: 20.0),
                              ),
                            ],
                          ),
                          SizedBox(height: 10),
                          Row(
                            children: [
                              Text(
                                'Stock Level:  ',
                                style: TextStyle(
                                  fontSize: 20.0,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                product.stockLevel != null
                                    ? toTitleCase(product.stockLevel!)
                                    : '',
                                style: TextStyle(fontSize: 20.0),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              Text(
                                'Quantity:  ',
                                style: TextStyle(
                                  fontSize: 20.0,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                product.quantity != null
                                    ? product.quantity.toString()
                                    : '',
                                style: TextStyle(fontSize: 20.0),
                              ),
                            ],
                          ),
                          SizedBox(height: 70),
                          Row(
                            children: [
                              Text(
                                'Last Updated:  ',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              Text(
                                product.lastUpdated.toLocal().toString().split(
                                  ' ',
                                )[0],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
    );
  }
}
