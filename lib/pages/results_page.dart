import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/pages/create_product.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/widgets/product_tile.dart';

class ResultsPage extends StatelessWidget {
  const ResultsPage({super.key});

  static const routeName = 'results';

  @override
  Widget build(BuildContext context) {
    final productProvider = context.watch<ProductProvider>();
    final searchResults = context.watch<ProductProvider>().products;
    final isLoading = productProvider.isLoading;
    final error = productProvider.error;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Results'),
        actions: [
          IconButton(
            icon: const Icon(Icons.home),
            onPressed: () {
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          final provider = Provider.of<ProductProvider>(context, listen: false);
          provider.clearProduct();

          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => CreateProduct()),
          );
        },
        tooltip: 'Add product',
        child: const Icon(Icons.add),
      ),
      body:
          isLoading
              ? const Center(
                child: CircularProgressIndicator(color: Colors.teal),
              )
              : error != null
              ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(error, textAlign: TextAlign.center),
                ),
              )
              : searchResults.isEmpty
              ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text("no products match your search"),
                    ElevatedButton(
                      onPressed: () {
                        final provider = Provider.of<ProductProvider>(
                          context,
                          listen: false,
                        );
                        provider.clearProduct();

                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => CreateProduct(),
                          ),
                        );
                      },
                      child: const Text('Add Product'),
                    ),
                  ],
                ),
              )
              : Padding(
                padding: EdgeInsets.all(8.0),
                child: ListView.builder(
                  itemCount: searchResults.length,
                  itemBuilder: (context, index) {
                    final ProductListing listing = searchResults[index];

                    return ProductTile(listing: listing);
                  },
                ),
              ),
    );
  }
}
