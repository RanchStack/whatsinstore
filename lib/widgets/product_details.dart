import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/main.dart';
import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/models/product.dart';
import 'package:whats_in_store_app/models/stock_level.dart';
import 'package:whats_in_store_app/models/store.dart';
import 'package:whats_in_store_app/pages/camera_page.dart';
import 'package:whats_in_store_app/pages/product_page.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/providers/request_provider.dart';
import 'package:whats_in_store_app/providers/user_provider.dart';
import 'package:whats_in_store_app/utils/text.dart';
import 'package:whats_in_store_app/widgets/store_picker.dart';

/// Form for adding a product ([isUpdate] false) or reporting stock for the
/// selected listing ([isUpdate] true).
class ProductDetails extends StatefulWidget {
  final bool isUpdate;

  const ProductDetails({required this.isUpdate, super.key});

  @override
  State<ProductDetails> createState() => _ProductDetailsState();
}

class _ProductDetailsState extends State<ProductDetails> {
  final _nameController = TextEditingController();
  final _brandController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _sizeController = TextEditingController();
  final _colorController = TextEditingController();
  final _flavorController = TextEditingController();
  final _priceController = TextEditingController();
  final _quantityController = TextEditingController();

  final _formKey = GlobalKey<FormState>();

  Listing? _listing;
  Store? _store;
  StockLevel? _stockLevel;
  String? _errorMessage;
  XFile? _imageFile;
  bool _saving = false;

  /// Product details can be changed by whoever added the product.
  bool get _canEditDetails {
    if (!widget.isUpdate) return true;
    final userId = context.read<UserProvider>().userId;
    return userId != null && _listing?.createdBy == userId;
  }

  @override
  void initState() {
    super.initState();
    if (!widget.isUpdate) return;

    final listing = context.read<ProductProvider>().product;
    _listing = listing;
    if (listing == null) return;

    _store = Store(
      id: listing.storeId,
      name: listing.storeName,
      city: listing.storeCity,
      address: listing.storeAddress,
    );
    _nameController.text = listing.name;
    _brandController.text = listing.brand ?? '';
    _descriptionController.text = listing.description ?? '';
    _sizeController.text = listing.size ?? '';
    _colorController.text = listing.color ?? '';
    _flavorController.text = listing.flavor ?? '';
    _priceController.text = listing.price?.toStringAsFixed(2) ?? '';
    _quantityController.text = listing.quantity?.toString() ?? '';
    _stockLevel = listing.stockLevel;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _descriptionController.dispose();
    _sizeController.dispose();
    _colorController.dispose();
    _flavorController.dispose();
    _priceController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  ProductInput _productInput() => ProductInput(
    name: cleanText(_nameController.text),
    brand: nullIfEmpty(_brandController.text),
    description: nullIfEmpty(_descriptionController.text),
    size: nullIfEmpty(_sizeController.text),
    color: nullIfEmpty(_colorController.text),
    flavor: nullIfEmpty(_flavorController.text),
  );

  StockReportInput _reportInput() {
    final price = _priceController.text.trim();
    final qty = _quantityController.text.trim();
    return StockReportInput(
      stockLevel: _stockLevel,
      price: price.isEmpty ? null : double.parse(price),
      quantity: qty.isEmpty ? null : int.parse(qty),
    );
  }

  Future<void> _onSave() async {
    if (_saving || !_formKey.currentState!.validate()) return;

    final productProvider = context.read<ProductProvider>();
    final requestProvider = context.read<RequestProvider>();
    final userId = context.read<UserProvider>().userId;

    setState(() {
      _saving = true;
      _errorMessage = null;
    });

    try {
      if (!widget.isUpdate) {
        await productProvider.addProduct(
          _productInput(),
          _store!.id,
          _reportInput(),
          _imageFile,
        );
        if (mounted) {
          Navigator.pushReplacementNamed(context, ProductPage.routeName);
        }
      } else {
        await productProvider.reportStock(
          _reportInput(),
          _imageFile,
          details: _canEditDetails ? _productInput() : null,
        );
        if (userId != null) await requestProvider.refresh(userId);
        if (mounted) Navigator.pop(context);
      }
    } catch (ex) {
      if (mounted) {
        setState(() {
          _saving = false;
          _errorMessage = 'Could not save: $ex';
        });
      }
    }
  }

  Future<void> _takePhoto() async {
    if (globalCameras.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('No camera available')));
      return;
    }
    final file = await Navigator.push<XFile>(
      context,
      MaterialPageRoute(builder: (_) => CameraPage(cameras: globalCameras)),
    );
    if (file != null && mounted) setState(() => _imageFile = file);
  }

  TextFormField _text(
    String key,
    TextEditingController controller,
    String label, {
    bool enabled = true,
    int? maxLength,
  }) {
    return TextFormField(
      key: ValueKey(key),
      controller: controller,
      enabled: enabled,
      maxLength: maxLength,
      decoration: InputDecoration(labelText: label, counterText: ''),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canEdit = _canEditDetails;

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(2.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              if (_errorMessage != null) ...[
                Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
                const SizedBox(height: 16),
              ],
              ElevatedButton(
                key: const ValueKey('camera'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(70, 70),
                ),
                onPressed: _takePhoto,
                child: Icon(
                  _imageFile == null ? Icons.camera_alt_rounded : Icons.check,
                  size: 40,
                ),
              ),
              if (_imageFile != null) const Text('Photo added'),

              TextFormField(
                key: const ValueKey('name'),
                controller: _nameController,
                enabled: !widget.isUpdate,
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
                initialValue: _store,
                enabled: !widget.isUpdate,
                onChanged: (store) => _store = store,
              ),

              if (widget.isUpdate && !canEdit)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text(
                    'Only the person who added this product can change its details.',
                    style: TextStyle(color: Colors.black54),
                  ),
                ),
              _text('brand', _brandController, 'Brand', enabled: canEdit),
              _text(
                'description',
                _descriptionController,
                'Description',
                enabled: canEdit,
                maxLength: 2000,
              ),
              _text('size', _sizeController, 'Size', enabled: canEdit),
              _text('color', _colorController, 'Color', enabled: canEdit),
              _text('flavor', _flavorController, 'Flavor', enabled: canEdit),

              TextFormField(
                key: const ValueKey('price'),
                controller: _priceController,
                decoration: const InputDecoration(labelText: 'Price'),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (value) {
                  final v = value?.trim() ?? '';
                  if (v.isEmpty) return null;
                  final price = double.tryParse(v);
                  if (price == null || price < 0) return 'Enter a valid price';
                  return null;
                },
              ),

              DropdownButtonFormField<StockLevel?>(
                key: const ValueKey('level'),
                initialValue: _stockLevel,
                decoration: const InputDecoration(labelText: 'Stock Level'),
                items: [
                  const DropdownMenuItem<StockLevel?>(
                    value: null,
                    child: Text(' '),
                  ),
                  for (final level in StockLevel.values)
                    DropdownMenuItem<StockLevel?>(
                      value: level,
                      child: Text(level.label),
                    ),
                ],
                onChanged: (value) => setState(() => _stockLevel = value),
              ),

              TextFormField(
                key: const ValueKey('qty'),
                controller: _quantityController,
                decoration: const InputDecoration(labelText: 'Quantity'),
                keyboardType: TextInputType.number,
                validator: (value) {
                  final v = value?.trim() ?? '';
                  if (v.isEmpty) return null;
                  final qty = int.tryParse(v);
                  if (qty == null || qty < 0) return 'Enter a whole number';
                  return null;
                },
              ),
              const SizedBox(height: 20),

              ElevatedButton(
                onPressed: _saving ? null : _onSave,
                child: Text(
                  widget.isUpdate ? 'Save Stock Update' : 'Save Product',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
