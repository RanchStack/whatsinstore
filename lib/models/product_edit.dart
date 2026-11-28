import 'package:whats_in_store_app/utils/options.dart';

/// One entry in a product's history (a row of `public.product_edits`).
class ProductEdit {
  final int id;
  final String productId;
  final String? variantId;
  final String? editorId;
  final String? editorName;
  final bool isCreate;
  final Map<String, dynamic> oldValues;
  final Map<String, dynamic> newValues;
  final DateTime createdAt;

  const ProductEdit({
    required this.id,
    required this.productId,
    this.variantId,
    this.editorId,
    this.editorName,
    required this.isCreate,
    this.oldValues = const {},
    required this.newValues,
    required this.createdAt,
  });

  factory ProductEdit.fromMap(Map<String, dynamic> map) {
    final editor = map['editor'] as Map<String, dynamic>?;
    return ProductEdit(
      id: (map['id'] as num).toInt(),
      productId: map['product_id'] as String,
      variantId: map['variant_id'] as String?,
      editorId: map['editor_id'] as String?,
      editorName:
          editor?['username'] as String? ?? editor?['display_name'] as String?,
      isCreate: map['action'] == 'insert',
      oldValues: (map['old_values'] as Map<String, dynamic>?) ?? const {},
      newValues: (map['new_values'] as Map<String, dynamic>?) ?? const {},
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
    );
  }

  bool get isVariant => variantId != null;

  /// An update can be undone by writing its old values back.
  bool get canRestore => !isCreate && oldValues.isNotEmpty;

  /// Human-readable lines: "Brand: Old → New".
  List<String> describe() {
    return [
      for (final key in newValues.keys)
        isCreate
            ? '${fieldLabel(key)}: ${formatValue(key, newValues[key])}'
            : '${fieldLabel(key)}: ${formatValue(key, oldValues[key])} → '
                '${formatValue(key, newValues[key])}',
    ];
  }

  static String fieldLabel(String key) => switch (key) {
    'image_path' => 'Photo',
    'discontinued_at' => 'Still sold',
    'options' => 'Size/flavor',
    _ => optionKeyLabel(key),
  };

  static String formatValue(String key, Object? value) {
    if (key == 'discontinued_at') return value == null ? 'yes' : 'no';
    if (key == 'image_path') return value == null ? 'none' : 'new photo';
    if (key == 'options') return optionsLabel(parseOptions(value));
    if (value == null || value == '') return '(empty)';
    return value.toString();
  }
}
