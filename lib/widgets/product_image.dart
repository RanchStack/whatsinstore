import 'package:flutter/material.dart';

/// A product photo, or a placeholder icon when there isn't one (or it fails to load).
class ProductImage extends StatelessWidget {
  final String? url;
  final double size;
  final bool bordered;

  const ProductImage({
    required this.url,
    required this.size,
    this.bordered = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final placeholder = Icon(
      Icons.image,
      size: size,
      color: Colors.teal.shade900,
    );
    if (url == null) return placeholder;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(bordered ? 16 : 8),
        border:
            bordered
                ? Border.all(color: Colors.teal.shade900, width: 4.0)
                : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.network(
        url!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => placeholder,
      ),
    );
  }
}
