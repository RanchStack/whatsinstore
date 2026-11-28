import 'package:flutter/material.dart';
import 'package:whats_in_store_app/controllers/product_controller.dart';
import 'package:whats_in_store_app/models/listing.dart';
import 'package:whats_in_store_app/utils/text.dart';
import 'package:whats_in_store_app/widgets/options_editor.dart';
import 'package:whats_in_store_app/widgets/stock_fields.dart';

/// Result of [showAddVariantDialog].
class AddVariantResult {
  /// The new variant's id, or null when it was sent as a suggestion.
  final String? variantId;
  final String message;

  const AddVariantResult(this.variantId, this.message);
}

/// Adds a size/flavor to a product. When the product so far has one plain variant,
/// it first asks what that existing one is, so the two can be told apart.
Future<AddVariantResult?> showAddVariantDialog(
  BuildContext context, {
  required String productId,
  required List<VariantListing> variants,
  required bool canEdit,
}) {
  return showDialog<AddVariantResult>(
    context: context,
    builder:
        (_) => _AddVariantDialog(
          productId: productId,
          variants: variants,
          canEdit: canEdit,
        ),
  );
}

class _AddVariantDialog extends StatefulWidget {
  final String productId;
  final List<VariantListing> variants;
  final bool canEdit;

  const _AddVariantDialog({
    required this.productId,
    required this.variants,
    required this.canEdit,
  });

  @override
  State<_AddVariantDialog> createState() => _AddVariantDialogState();
}

class _AddVariantDialogState extends State<_AddVariantDialog> {
  final _formKey = GlobalKey<FormState>();
  final _existing = OptionsController();
  final _newOptions = OptionsController();
  final _barcode = TextEditingController();
  bool _saving = false;
  String? _error;

  VariantListing? get _plainVariant {
    final plain = widget.variants.where((v) => v.variant.isPlain).toList();
    return plain.length == 1 ? plain.first : null;
  }

  @override
  void dispose() {
    _existing.dispose();
    _newOptions.dispose();
    _barcode.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final plain = _plainVariant;
    final existingOptions = _existing.options;
    final newOptions = _newOptions.options;

    if (newOptions.isEmpty) {
      setState(() => _error = 'Describe the new size/flavor.');
      return;
    }
    if (plain != null && existingOptions.isEmpty) {
      setState(() => _error = 'Describe the one already listed, too.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    final controller = ProductController.instance;
    try {
      if (!widget.canEdit) {
        await controller.suggestEdit(
          productId: widget.productId,
          changes: {
            'new_variant': {
              'options': newOptions,
              if (nullIfEmpty(_barcode.text) != null)
                'barcode': cleanText(_barcode.text),
            },
            if (plain != null)
              'existing_variant': {
                'id': plain.variantId,
                'options': existingOptions,
              },
          },
        );
        if (mounted) {
          Navigator.of(
            context,
          ).pop(const AddVariantResult(null, 'Suggestion sent to the store.'));
        }
        return;
      }

      if (plain != null) {
        await controller.updateVariant(plain.variantId, {
          'options': existingOptions,
        });
      }
      final variant = await controller.addVariant(
        widget.productId,
        newOptions,
        barcode: _barcode.text,
      );
      if (mounted) {
        Navigator.of(
          context,
        ).pop(AddVariantResult(variant.id, 'Added ${variant.label}.'));
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = '$e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final plain = _plainVariant;
    final heading = Theme.of(context).textTheme.titleSmall;

    return AlertDialog(
      title: const Text('New size/flavor'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!widget.canEdit)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Text(
                      'This store manages its own listings, so this will be sent to them as a suggestion.',
                    ),
                  ),
                if (_error != null)
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                if (plain != null) ...[
                  Text('The one already listed', style: heading),
                  OptionsEditor(controller: _existing),
                  const SizedBox(height: 16),
                  Text('The new one', style: heading),
                ],
                OptionsEditor(controller: _newOptions),
                TextFormField(
                  controller: _barcode,
                  decoration: const InputDecoration(
                    labelText: 'Barcode (optional)',
                  ),
                  keyboardType: TextInputType.number,
                  validator: validateBarcode,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _saving ? null : _save,
          child: Text(widget.canEdit ? 'Add' : 'Send suggestion'),
        ),
      ],
    );
  }
}
