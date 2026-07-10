import 'package:flutter/material.dart';
import 'package:whats_in_store_app/pages/home_page.dart';
import 'package:whats_in_store_app/widgets/product_details.dart';

class StockUpdatePage extends StatelessWidget {
  const StockUpdatePage({super.key});

  static const routeName = 'update';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Stock Update Page'),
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
      body: Padding(
        padding: EdgeInsets.all(16.0),
        child: ProductDetails(isUpdate: true),
      ),
    );
  }
}
