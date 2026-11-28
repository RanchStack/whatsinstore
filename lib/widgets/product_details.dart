import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/main.dart';
import 'package:whats_in_store_app/models/product.dart';
import 'package:whats_in_store_app/pages/camera_page.dart';
import 'package:whats_in_store_app/pages/product_page.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/providers/request_provider.dart';

class ProductDetails extends StatefulWidget {
  final bool isUpdate;

  const ProductDetails({required this.isUpdate, super.key});

  @override
  State<ProductDetails> createState() => _ProductDetailsState();
}

class _ProductDetailsState extends State<ProductDetails> {
  final _nameController = TextEditingController();
  final _storeController = TextEditingController();
  final _cityController = TextEditingController();
  final _brandController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _sizeController = TextEditingController();
  final _colorController = TextEditingController();
  final _flavorController = TextEditingController();
  final _priceController = TextEditingController();
  final _quantityController = TextEditingController();

  final _formKey = GlobalKey<FormState>();

  Product? _product;
  String? _selectedStockLevel = '';
  String? _errorMessage;
  XFile? imageFile;

  @override
  void initState() {
    super.initState();
    _product = Provider.of<ProductProvider>(context, listen: false).product;

    if (_product != null) {
      _nameController.text = _product!.name;
      _storeController.text = _product!.store;
      _cityController.text = _product!.city;
      _brandController.text = _product!.brand ?? '';
      _descriptionController.text = _product!.description ?? '';
      _sizeController.text = _product!.size ?? '';
      _colorController.text = _product!.color ?? '';
      _flavorController.text = _product!.flavor ?? '';
      _priceController.text = _product!.price?.toStringAsFixed(2) ?? '';
      _quantityController.text = _product!.quantity?.toString() ?? '';
      _selectedStockLevel = _product!.stockLevel ?? '';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _storeController.dispose();
    _cityController.dispose();
    _brandController.dispose();
    _descriptionController.dispose();
    _sizeController.dispose();
    _colorController.dispose();
    _flavorController.dispose();
    _priceController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  Future<void> _onSave() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    var newProduct = Product(
      id: _product?.id,
      name: _nameController.text.trim().toLowerCase(),
      store: _storeController.text.trim().toLowerCase(),
      city: _cityController.text.trim().toLowerCase(),
      brand:
          _brandController.text.trim().isNotEmpty
              ? _brandController.text.trim().toLowerCase()
              : null,
      description:
          _descriptionController.text.trim().isNotEmpty
              ? _descriptionController.text.trim().toLowerCase()
              : null,
      size:
          _sizeController.text.trim().isNotEmpty
              ? _sizeController.text.trim().toLowerCase()
              : null,
      color:
          _colorController.text.trim().isNotEmpty
              ? _colorController.text.trim().toLowerCase()
              : null,
      flavor:
          _flavorController.text.trim().isNotEmpty
              ? _flavorController.text.trim().toLowerCase()
              : null,
      price:
          _priceController.text.trim().isNotEmpty
              ? double.parse(_priceController.text.trim())
              : null,
      quantity:
          _quantityController.text.trim().isNotEmpty
              ? int.parse(_quantityController.text.trim())
              : null,
      stockLevel: _selectedStockLevel,
      lastUpdated: DateTime.now(),
      isRequested: false,
    );

    final productProvider = Provider.of<ProductProvider>(
      context,
      listen: false,
    );
    final requestProvider = Provider.of<RequestProvider>(
      context,
      listen: false,
    );

    setState(() => _errorMessage = null);

    try {
      if (_product == null) {
        // addProduct stores the saved product (with its new id) in the provider.
        // Photo upload is re-enabled with Supabase Storage (Stage 0).
        await productProvider.addProduct(newProduct, null);
        if (mounted) {
          Navigator.pushReplacementNamed(context, ProductPage.routeName);
        }
      } else {
        await productProvider.updateProduct(newProduct, null);
        final saved = productProvider.product;
        if (saved != null) requestProvider.updateProductInRequests(saved);
        if (mounted) Navigator.pop(context);
      }
    } catch (ex) {
      if (mounted) {
        setState(() => _errorMessage = 'Could not save product: $ex');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(2.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              if (_errorMessage != null) ...[
                Text(_errorMessage!, style: TextStyle(color: Colors.red)),
                const SizedBox(height: 16),
              ],
              ElevatedButton(
                style: ElevatedButton.styleFrom(minimumSize: Size(70, 70)),
                onPressed: () async {
                  if (globalCameras.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('No camera available')),
                    );
                    return;
                  }
                  imageFile = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => CameraPage(cameras: globalCameras),
                    ),
                  );
                },
                child: Icon(Icons.camera_alt_rounded, size: 40),
              ),

              TextFormField(
                key: ValueKey('name'),
                controller: _nameController,
                enabled: widget.isUpdate ? false : true,
                decoration: const InputDecoration(labelText: 'Product Name'),
                validator:
                    (value) =>
                        value == null || value.isEmpty
                            ? "Product Name is required"
                            : null,
              ),

              TextFormField(
                key: Key('store'),
                controller: _storeController,
                enabled: widget.isUpdate ? false : true,
                decoration: const InputDecoration(labelText: 'Store'),
                validator:
                    (value) =>
                        value == null || value.isEmpty
                            ? "Store is required"
                            : null,
              ),

              TextFormField(
                key: Key('city'),
                controller: _cityController,
                enabled: widget.isUpdate ? false : true,
                decoration: const InputDecoration(labelText: 'City'),
                validator:
                    (value) =>
                        value == null || value.isEmpty
                            ? "Product City is required"
                            : null,
              ),

              TextFormField(
                key: ValueKey('brand'),
                controller: _brandController,
                decoration: const InputDecoration(labelText: 'Brand'),
              ),

              TextFormField(
                key: ValueKey('description'),
                controller: _descriptionController,
                decoration: const InputDecoration(labelText: 'Description'),
              ),

              TextFormField(
                key: ValueKey('size'),
                controller: _sizeController,
                decoration: const InputDecoration(labelText: 'Size'),
              ),

              TextFormField(
                key: ValueKey('color'),
                controller: _colorController,
                decoration: const InputDecoration(labelText: 'Color'),
              ),

              TextFormField(
                key: ValueKey('flavor'),
                controller: _flavorController,
                decoration: const InputDecoration(labelText: 'Flavor'),
              ),

              TextFormField(
                key: ValueKey('price'),
                controller: _priceController,
                decoration: const InputDecoration(labelText: 'Price'),
                keyboardType: TextInputType.numberWithOptions(decimal: true),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return null;
                  } else if (double.tryParse(value) == null) {
                    return "Enter a valid price";
                  }
                  return null;
                },
              ),

              DropdownButtonFormField<String>(
                key: ValueKey('level'),
                value: _selectedStockLevel,
                decoration: const InputDecoration(labelText: 'Stock Level'),
                items:
                    ['', 'None', 'Few', 'Some', 'Lots'].map((String level) {
                      return DropdownMenuItem<String>(
                        value: level,
                        child: Text(level.isEmpty ? ' ' : level),
                      );
                    }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedStockLevel =
                        value?.trim().isEmpty ?? true ? null : value;
                  });
                },
              ),

              TextFormField(
                key: ValueKey('qty'),
                controller: _quantityController,
                decoration: const InputDecoration(labelText: 'Quantity'),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return null;
                  } else if (int.tryParse(value.trim()) == null) {
                    return "Enter a whole number";
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              ElevatedButton(
                onPressed: _onSave,
                child: const Text('Save Product'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
