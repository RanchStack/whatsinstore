import 'package:whats_in_store_app/utils/options.dart';

/// One specific size/color/flavor of a product (a row of `public.product_variants`).
class Variant {
  final String id;
  final String productId;
  final Map<String, String> options;
  final String? barcode;
  final String? imagePath;
  final DateTime? discontinuedAt;

  const Variant({
    required this.id,
    required this.productId,
    this.options = const {},
    this.barcode,
    this.imagePath,
    this.discontinuedAt,
  });

  factory Variant.fromMap(Map<String, dynamic> map) => Variant(
    id: map['id'] as String,
    productId: map['product_id'] as String,
    options: parseOptions(map['options']),
    barcode: map['barcode'] as String?,
    imagePath: map['image_path'] as String?,
    discontinuedAt:
        map['discontinued_at'] == null
            ? null
            : DateTime.parse(map['discontinued_at'] as String).toLocal(),
  );

  String get label => optionsLabel(options);
  bool get isDiscontinued => discontinuedAt != null;
  bool get isPlain => options.isEmpty;
}
