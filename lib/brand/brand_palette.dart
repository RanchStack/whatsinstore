import 'package:flutter/painting.dart';
import 'package:whats_in_store_app/theme.dart';

/// The three colours the logo is drawn with. Defaults are the brand tokens in
/// [AppColors]; green and rose are semantic app colours and never appear in
/// the logo. The brand lab overrides these to try alternatives.
class BrandPalette {
  final Color indigo;
  final Color yellow;
  final Color white;

  const BrandPalette({
    this.indigo = AppColors.primary,
    this.yellow = AppColors.discovery,
    this.white = AppColors.canvas,
  });

  BrandPalette copyWith({Color? indigo, Color? yellow, Color? white}) =>
      BrandPalette(
        indigo: indigo ?? this.indigo,
        yellow: yellow ?? this.yellow,
        white: white ?? this.white,
      );
}
