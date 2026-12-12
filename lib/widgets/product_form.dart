import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/models/product.dart';
import 'package:whats_in_store_app/models/store.dart';
import 'package:whats_in_store_app/pages/product_page.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/utils/text.dart';
import 'package:whats_in_store_app/widgets/category_field.dart';
import 'package:whats_in_store_app/widgets/options_editor.dart';
import 'package:whats_in_store_app/widgets/photo_button.dart';
import 'package:whats_in_store_app/widgets/stock_fields.dart';
import 'package:whats_in_store_app/widgets/store_picker.dart';
import 'package:whats_in_store_app/theme.dart';

/// Form for adding a new product at a store.
class ProductForm extends StatefulWidget {
  const ProductForm({super.key});

  @override
  State<ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<ProductForm> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _brand = TextEditingController();
  final _description = TextEditingController();
  final _category = TextEditingController();
  final _barcode = TextEditingController();
  final _options = OptionsController();
  final _stock = StockFieldsController();

  Store? _store;
  XFile? _image;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _brand.dispose();
    _description.dispose();
    _category.dispose();
    _barcode.dispose();
    _options.dispose();
    _stock.dispose();
    super.dispose();
  }

  Future<void> _onSave() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await context.read<ProductProvider>().addProduct(
        product: ProductInput(
          name: cleanText(_name.text),
          brand: nullIfEmpty(_brand.text),
          description: nullIfEmpty(_description.text),
          category: nullIfEmpty(_category.text),
        ),
        storeId: _store!.id,
        options: _options.options,
        barcode: nullIfEmpty(_barcode.text),
        report: _stock.value,
        image: _image,
      );
      if (mounted) {
        Navigator.pushReplacementNamed(context, ProductPage.routeName);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not save: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final heading = Theme.of(context).textTheme.titleMedium;

    return SingleChildScrollView(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_error != null) ...[
              Text(_error!, style: const TextStyle(color: AppColors.error)),
              const SizedBox(height: 16),
            ],
            Center(
              child: PhotoButton(
                image: _image,
                onChanged: (file) => setState(() => _image = file),
              ),
            ),
            TextFormField(
              key: const ValueKey('name'),
              controller: _name,
              maxLength: 160,
              decoration: const InputDecoration(
                labelText: 'Product Name',
                counterText: '',
              ),
              validator:
                  (value) =>
                      cleanText(value).isEmpty
                          ? 'Product Name is required'
                          : null,
            ),
            StorePicker(
              key: const ValueKey('store'),
              onChanged: (store) => _store = store,
            ),
            TextFormField(
              key: const ValueKey('brand'),
              controller: _brand,
              decoration: const InputDecoration(labelText: 'Brand'),
            ),
            CategoryField(controller: _category),
            TextFormField(
              key: const ValueKey('description'),
              controller: _description,
              maxLength: 2000,
              maxLines: null,
              decoration: const InputDecoration(
                labelText: 'Description',
                counterText: '',
              ),
            ),
            const SizedBox(height: 20),
            Text('Size, color, flavor', style: heading),
            const Text(
              'Describe the one you found. Other sizes or flavors can be added later.',
              style: TextStyle(color: AppColors.muted),
            ),
            OptionsEditor(controller: _options),
            TextFormField(
              key: const ValueKey('barcode'),
              controller: _barcode,
              decoration: const InputDecoration(
                labelText: 'Barcode (optional)',
              ),
              keyboardType: TextInputType.number,
              validator: validateBarcode,
            ),
            const SizedBox(height: 20),
            Text('In stock now?', style: heading),
            StockFields(controller: _stock),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _saving ? null : _onSave,
              child: const Text('Save Product'),
            ),
          ],
        ),
      ),
    );
  }
}
