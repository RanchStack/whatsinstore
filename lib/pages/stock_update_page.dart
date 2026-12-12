import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/controllers/product_controller.dart';
import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/models/product.dart';
import 'package:whats_in_store_app/providers/product_provider.dart';
import 'package:whats_in_store_app/providers/request_provider.dart';
import 'package:whats_in_store_app/providers/user_provider.dart';
import 'package:whats_in_store_app/utils/dates.dart';
import 'package:whats_in_store_app/utils/options.dart';
import 'package:whats_in_store_app/utils/text.dart';
import 'package:whats_in_store_app/widgets/add_variant_dialog.dart';
import 'package:whats_in_store_app/widgets/category_field.dart';
import 'package:whats_in_store_app/widgets/options_editor.dart';
import 'package:whats_in_store_app/widgets/photo_button.dart';
import 'package:whats_in_store_app/widgets/stock_fields.dart';
import 'package:whats_in_store_app/widgets/variant_chips.dart';
import 'package:whats_in_store_app/theme.dart';

/// Post a stock report for one variant, and optionally fix the product's details.
class StockUpdatePage extends StatefulWidget {
  const StockUpdatePage({super.key});

  static const routeName = 'update';

  @override
  State<StockUpdatePage> createState() => _StockUpdatePageState();
}

class _StockUpdatePageState extends State<StockUpdatePage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _brand = TextEditingController();
  final _description = TextEditingController();
  final _category = TextEditingController();
  final _barcode = TextEditingController();
  final _stock = StockFieldsController();
  OptionsController _options = OptionsController();

  ProductListing? _listing;
  String? _variantId;
  bool _discontinued = false;
  XFile? _image;

  /// Null while checking; false for a claimed store's product when not on its team.
  bool? _canEdit;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final provider = context.read<ProductProvider>();
    _listing = provider.product;
    final listing = _listing;
    if (listing == null) return;

    _name.text = listing.name;
    _brand.text = listing.brand ?? '';
    _description.text = listing.description ?? '';
    _category.text = listing.category ?? '';
    final selected = provider.selectedVariant;
    if (selected != null) _selectVariant(selected);

    ProductController.instance
        .canEditDirectly(listing)
        .then((v) => v, onError: (_) => false)
        .then((allowed) {
          if (mounted) setState(() => _canEdit = allowed);
        });
  }

  @override
  void dispose() {
    _name.dispose();
    _brand.dispose();
    _description.dispose();
    _category.dispose();
    _barcode.dispose();
    _stock.dispose();
    _options.dispose();
    super.dispose();
  }

  VariantListing? get _variant {
    for (final v in context.read<ProductProvider>().variants) {
      if (v.variantId == _variantId) return v;
    }
    return null;
  }

  void _selectVariant(VariantListing v) {
    _variantId = v.variantId;
    _discontinued = v.variant.isDiscontinued;
    _barcode.text = v.variant.barcode ?? '';
    final old = _options;
    _options = OptionsController(v.variant.options);
    // Dispose after the editor bound to it has been rebuilt.
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  Future<void> _addVariant() async {
    final provider = context.read<ProductProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final result = await showAddVariantDialog(
      context,
      productId: _listing!.productId,
      variants: provider.variants,
      canEdit: _canEdit ?? false,
    );
    if (result == null) return;
    messenger.showSnackBar(SnackBar(content: Text(result.message)));
    if (result.variantId == null) return;

    await provider.refreshSelected(selectVariantId: result.variantId);
    final added = provider.variants.where(
      (v) => v.variantId == result.variantId,
    );
    if (mounted && added.isNotEmpty) {
      setState(() => _selectVariant(added.first));
    }
  }

  Map<String, dynamic> _productChanges(ProductListing listing) {
    final input = ProductInput(
      name: cleanText(_name.text),
      brand: nullIfEmpty(_brand.text),
      description: nullIfEmpty(_description.text),
      category: nullIfEmpty(_category.text),
    );
    return {
      if (input.name != listing.name) 'name': input.name,
      if (input.brand != listing.brand) 'brand': input.brand,
      if (input.description != listing.description)
        'description': input.description,
      if (input.category != listing.category) 'category': input.category,
    };
  }

  Map<String, dynamic> _variantChanges(VariantListing variant) {
    final options = _options.options;
    final barcode = nullIfEmpty(_barcode.text);
    return {
      if (!sameOptions(options, variant.variant.options)) 'options': options,
      if (barcode != variant.variant.barcode) 'barcode': barcode,
      if (_discontinued != variant.variant.isDiscontinued)
        'discontinued_at':
            _discontinued ? DateTime.now().toUtc().toIso8601String() : null,
    };
  }

  Future<void> _onSave() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final listing = _listing!;
    final variant = _variant;
    if (variant == null) {
      setState(() => _error = 'Choose a size/flavor first.');
      return;
    }

    final productProvider = context.read<ProductProvider>();
    final requestProvider = context.read<RequestProvider>();
    final userId = context.read<UserProvider>().userId;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final controller = ProductController.instance;

    final productChanges = _productChanges(listing);
    final variantChanges = _variantChanges(variant);
    final report = _stock.value;
    final hasReport = !report.isEmpty || _image != null;

    if (productChanges.isEmpty && variantChanges.isEmpty && !hasReport) {
      setState(
        () =>
            _error =
                'Nothing to save yet. Add the stock level, price or a photo.',
      );
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final messages = <String>[];
    try {
      final canEdit = _canEdit ?? await controller.canEditDirectly(listing);
      if (productChanges.isNotEmpty || variantChanges.isNotEmpty) {
        if (canEdit) {
          if (productChanges.isNotEmpty) {
            await controller.updateProduct(
              listing.productId,
              ProductInput(
                name: cleanText(_name.text),
                brand: nullIfEmpty(_brand.text),
                description: nullIfEmpty(_description.text),
                category: nullIfEmpty(_category.text),
              ),
            );
          }
          if (variantChanges.isNotEmpty) {
            await controller.updateVariant(variant.variantId, variantChanges);
          }
          messages.add('Details saved');
        } else {
          if (productChanges.isNotEmpty) {
            await controller.suggestEdit(
              productId: listing.productId,
              changes: productChanges,
            );
          }
          if (variantChanges.isNotEmpty) {
            await controller.suggestEdit(
              productId: listing.productId,
              variantId: variant.variantId,
              changes: variantChanges,
            );
          }
          messages.add('Changes sent to the store as a suggestion');
        }
      }

      if (hasReport) {
        await controller.reportStock(
          variantId: variant.variantId,
          storeId: listing.storeId,
          report: report,
          image: _image,
        );
        productProvider.dropAnsweredRequests(variant.variantId);
        messages.add('Stock update posted');
      }

      await productProvider.refreshSelected(selectVariantId: variant.variantId);
      if (userId != null) await requestProvider.refresh(userId);
      messenger.showSnackBar(SnackBar(content: Text(messages.join(' · '))));
      navigator.pop();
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
    final provider = context.watch<ProductProvider>();
    final listing = _listing;
    final heading = Theme.of(context).textTheme.titleMedium;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Update Stock'),
        actions: [
          IconButton(
            icon: const Icon(Icons.home),
            onPressed: () {
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
          ),
        ],
      ),
      body:
          listing == null
              ? const Center(child: Text('No Product Selected'))
              : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        listing.name,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      Text('${listing.storeName}, ${listing.storeCity}'),
                      const SizedBox(height: 16),
                      if (_error != null) ...[
                        Text(
                          _error!,
                          style: const TextStyle(color: AppColors.error),
                        ),
                        const SizedBox(height: 12),
                      ],
                      Text('Which one?', style: heading),
                      const SizedBox(height: 4),
                      VariantChips(
                        variants: provider.variants,
                        selectedId: _variantId,
                        onSelected: (v) => setState(() => _selectVariant(v)),
                        onAdd: _canEdit == null ? null : _addVariant,
                      ),
                      if (_variant != null) _LastReport(_variant!),
                      const SizedBox(height: 16),
                      Center(
                        child: PhotoButton(
                          image: _image,
                          onChanged: (f) => setState(() => _image = f),
                        ),
                      ),
                      StockFields(controller: _stock),
                      CheckboxListTile(
                        key: const ValueKey('discontinued'),
                        contentPadding: EdgeInsets.zero,
                        value: _discontinued,
                        onChanged:
                            _variant == null
                                ? null
                                : (v) =>
                                    setState(() => _discontinued = v ?? false),
                        title: const Text('This size/flavor is discontinued'),
                      ),
                      const SizedBox(height: 8),
                      ExpansionTile(
                        key: const ValueKey('details'),
                        tilePadding: EdgeInsets.zero,
                        title: const Text('Fix product details'),
                        subtitle: const Text(
                          'Anyone can correct these. Every change is kept in the history.',
                        ),
                        children: [
                          if (_canEdit == false)
                            const Padding(
                              padding: EdgeInsets.only(bottom: 8),
                              child: Text(
                                'This store manages its own listings, so your changes will be sent to them as a suggestion.',
                                style: TextStyle(color: AppColors.muted),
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
                                (v) =>
                                    cleanText(v).isEmpty
                                        ? 'Product Name is required'
                                        : null,
                          ),
                          TextFormField(
                            key: const ValueKey('brand'),
                            controller: _brand,
                            decoration: const InputDecoration(
                              labelText: 'Brand',
                            ),
                          ),
                          CategoryField(controller: _category),
                          TextFormField(
                            key: const ValueKey('description'),
                            controller: _description,
                            maxLines: null,
                            maxLength: 2000,
                            decoration: const InputDecoration(
                              labelText: 'Description',
                              counterText: '',
                            ),
                          ),
                          if (_variant != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              'This size/flavor (${_variant!.label})',
                              style: heading,
                            ),
                            OptionsEditor(
                              key: ValueKey('options-$_variantId'),
                              controller: _options,
                            ),
                            TextFormField(
                              key: const ValueKey('barcode'),
                              controller: _barcode,
                              decoration: const InputDecoration(
                                labelText: 'Barcode',
                              ),
                              keyboardType: TextInputType.number,
                              validator: validateBarcode,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: _saving ? null : _onSave,
                        child: const Text('Save'),
                      ),
                    ],
                  ),
                ),
              ),
    );
  }
}

class _LastReport extends StatelessWidget {
  final VariantListing variant;

  const _LastReport(this.variant);

  @override
  Widget build(BuildContext context) {
    final parts = [
      if (variant.stockLevel != null) variant.stockLevel!.label,
      if (variant.price != null) '\$${variant.price!.toStringAsFixed(2)}',
      if (variant.quantity != null) 'qty ${variant.quantity}',
    ];
    final text =
        variant.hasReport && variant.reportedAt != null
            ? 'Last report: ${parts.isEmpty ? 'seen' : parts.join(' · ')}, ${timeAgo(variant.reportedAt!)}'
            : 'No stock reports yet';
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(text, style: const TextStyle(color: AppColors.muted)),
    );
  }
}
