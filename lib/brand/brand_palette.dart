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

/// What the logo sits on.
enum LogoSurface {
  /// White (the default): indigo pin, white interior, golden bag.
  light,

  /// White, in indigo only: the app icon, where a golden bag is too faint at
  /// small sizes.
  lightMono,

  /// Indigo, e.g. an indigo header: white pin,
  /// indigo interior, white bag, white letters, golden period.
  indigo,
}

/// The colour of each part of the logo on a given [LogoSurface].
class LogoColors {
  final Color pin;
  final Color interior;
  final Color bag;

  /// The bag's attachment dots, which read as holes in the bag.
  final Color bagDots;
  final Color letters;
  final Color period;

  const LogoColors({
    required this.pin,
    required this.interior,
    required this.bag,
    required this.bagDots,
    required this.letters,
    required this.period,
  });

  factory LogoColors.of(
    BrandPalette p, [
    LogoSurface surface = LogoSurface.light,
  ]) => switch (surface) {
    LogoSurface.light => LogoColors(
      pin: p.indigo,
      interior: p.white,
      bag: p.yellow,
      bagDots: p.white,
      letters: p.indigo,
      period: p.yellow,
    ),
    LogoSurface.lightMono => LogoColors(
      pin: p.indigo,
      interior: p.white,
      bag: p.indigo,
      bagDots: p.white,
      letters: p.indigo,
      period: p.indigo,
    ),
    LogoSurface.indigo => LogoColors(
      pin: p.white,
      interior: p.indigo,
      bag: p.white,
      bagDots: p.indigo,
      letters: p.white,
      period: p.yellow,
    ),
  };
}
