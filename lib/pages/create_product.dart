import 'package:flutter/material.dart';
import 'package:whats_in_store_app/pages/home_page.dart';
import 'package:whats_in_store_app/widgets/product_details.dart';

class CreateProduct extends StatefulWidget {
  const CreateProduct({super.key});

  static const routeName = 'create_product';

  @override
  State<StatefulWidget> createState() => _CreateProductState();
}

class _CreateProductState extends State<CreateProduct> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Product Page'),
        actions: [
          IconButton(
            icon: const Icon(Icons.home),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const HomePage(),
                ),
              );
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ProductDetails(isUpdate: false),
      ),
    );
  }
}
