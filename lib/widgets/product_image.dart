import 'package:flutter/material.dart';
import 'package:whats_in_store_app/theme.dart';

/// A product photo, or a placeholder when there isn't one (or it fails to load).
class ProductImage extends StatelessWidget {
  final String? url;

  /// Width and height; null fills the space given, with square corners.
  final double? size;
  final bool bordered;

  const ProductImage({
    required this.url,
    required this.size,
    this.bordered = false,
    super.key,
  });

  const ProductImage.fill({required this.url, super.key})
    : size = null,
      bordered = false;

  @override
  Widget build(BuildContext context) {
    final side = size ?? double.infinity;
    final radius = BorderRadius.circular(
      size == null
          ? 0
          : bordered
          ? 18
          : 10,
    );
    final placeholder = Container(
      width: side,
      height: side,
      decoration: BoxDecoration(
        color: AppColors.primaryWash,
        borderRadius: radius,
      ),
      child: Icon(
        Icons.shopping_bag_outlined,
        size: size == null ? 52 : size! * 0.45,
        color: AppColors.primary,
      ),
    );
    if (url == null) return placeholder;

    return Container(
      width: side,
      height: side,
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
