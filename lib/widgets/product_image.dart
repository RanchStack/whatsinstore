import 'package:flutter/material.dart';
import 'package:whats_in_store_app/theme.dart';

/// A product photo, or a placeholder when there isn't one (or it fails to load).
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
    final radius = BorderRadius.circular(bordered ? 18 : 10);
    final placeholder = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.primaryWash,
        borderRadius: radius,
      ),
      child: Icon(
        Icons.shopping_basket_outlined,
        size: size * 0.45,
        color: AppColors.primary,
      ),
    );
    if (url == null) return placeholder;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: radius,
        border: bordered ? Border.all(color: AppColors.line, width: 1) : null,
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
