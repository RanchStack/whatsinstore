import 'package:flutter/material.dart';
import 'package:whats_in_store_app/models/listing.dart';

/// Choose between a product's sizes/flavors.
class VariantChips extends StatelessWidget {
  final List<VariantListing> variants;
  final String? selectedId;
  final ValueChanged<VariantListing> onSelected;

  /// Shows a "New size/flavor" chip when set.
  final VoidCallback? onAdd;
  final String addLabel;

  const VariantChips({
    required this.variants,
    required this.selectedId,
    required this.onSelected,
    this.onAdd,
    this.addLabel = 'New size/flavor',
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final v in variants)
          ChoiceChip(
            key: ValueKey('variant-${v.variantId}'),
            label: Text(
              v.label,
              style:
                  v.variant.isDiscontinued
                      ? const TextStyle(decoration: TextDecoration.lineThrough)
                      : null,
            ),
            selected: v.variantId == selectedId,
            onSelected: (_) => onSelected(v),
          ),
        if (onAdd != null)
          ActionChip(
            key: const ValueKey('add-variant'),
            avatar: const Icon(Icons.add, size: 18),
            label: Text(addLabel),
            onPressed: onAdd,
          ),
      ],
    );
  }
}
