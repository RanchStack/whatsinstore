import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:whats_in_store_app/brand/brand_palette.dart';
import 'package:whats_in_store_app/brand/geometry/mark_body.dart';
import 'package:whats_in_store_app/brand/geometry/shopping_bag.dart';
import 'package:whats_in_store_app/brand/wordmark.dart';

/// Every tunable of the logo family. The static logo, the logo variants and
/// the splash animation all draw from one [LogoSpec], so they can't drift.
class LogoSpec {
  final BrandPalette palette;

  // Location pin.
  final double ringThickness;
  final double pinLength;
  final double pinCurvature;
  final double pinTipRadius;

  // Magnifying glass (shares ringThickness).
  final double handleWidth;
  final double handleLength;

  final ShoppingBag bag;
  final WordmarkStyle wordmark;

  /// Stacked: icon width, and icon-to-wordmark gap, in wordmark font sizes.
  final double stackedIconSize;
  final double stackedGap;

  /// Horizontal: icon height, and icon-to-wordmark gap, in font sizes.
  final double horizontalIconSize;
  final double horizontalGap;

  const LogoSpec({
    this.palette = const BrandPalette(),
    this.ringThickness = 0.241,
    this.pinLength = 1.645,
    this.pinCurvature = 0.102,
    this.pinTipRadius = 0.101,
    this.handleWidth = 0.402,
    this.handleLength = 2.003,
    this.bag = const ShoppingBag(),
    this.wordmark = const WordmarkStyle(),
    this.stackedIconSize = 1.3,
    this.stackedGap = 0.202,
    this.horizontalIconSize = 0.997,
    this.horizontalGap = 0.201,
  });

  MarkBody get pin => MarkBody.pin(
    thickness: ringThickness,
    length: pinLength,
    curvature: pinCurvature,
    tipRadius: pinTipRadius,
  );

  MarkBody get magnifier => MarkBody.magnifier(
    thickness: ringThickness,
    handleWidth: handleWidth,
    handleLength: handleLength,
  );

  LogoSpec copyWith({
    BrandPalette? palette,
    double? ringThickness,
    double? pinLength,
    double? pinCurvature,
    double? pinTipRadius,
    double? handleWidth,
    double? handleLength,
    ShoppingBag? bag,
    WordmarkStyle? wordmark,
    double? stackedIconSize,
    double? stackedGap,
    double? horizontalIconSize,
    double? horizontalGap,
  }) => LogoSpec(
    palette: palette ?? this.palette,
    ringThickness: ringThickness ?? this.ringThickness,
    pinLength: pinLength ?? this.pinLength,
    pinCurvature: pinCurvature ?? this.pinCurvature,
    pinTipRadius: pinTipRadius ?? this.pinTipRadius,
    handleWidth: handleWidth ?? this.handleWidth,
    handleLength: handleLength ?? this.handleLength,
    bag: bag ?? this.bag,
    wordmark: wordmark ?? this.wordmark,
    stackedIconSize: stackedIconSize ?? this.stackedIconSize,
    stackedGap: stackedGap ?? this.stackedGap,
    horizontalIconSize: horizontalIconSize ?? this.horizontalIconSize,
    horizontalGap: horizontalGap ?? this.horizontalGap,
  );
}

/// Paints a mark (pin, magnifier or anything between) with the bag inside.
/// [radius] is the outer radius of the ring, [centre] its centre.
void paintMark(
  Canvas canvas, {
  required MarkBody body,
  required LogoSpec spec,
  required Offset centre,
  required double radius,
  LogoSurface surface = LogoSurface.light,
}) {
  final colors = LogoColors.of(spec.palette, surface);
  canvas.save();
  canvas.translate(centre.dx, centre.dy);
  canvas.scale(radius);
  canvas.drawPath(body.body(), Paint()..color = colors.pin);
  canvas.drawOval(body.interior, Paint()..color = colors.interior);
  spec.bag.paint(
    canvas,
    centre: Offset.zero,
    radius: body.innerRadius,
    fill: colors.bag,
    detail: colors.bagDots,
  );
  canvas.restore();
}

enum LogoVariant { stacked, horizontal, icon, search }

/// A static logo, sized to fit its constraints while keeping its proportions.
class BrandLogo extends StatelessWidget {
  final LogoSpec spec;
  final LogoVariant variant;
  final LogoSurface surface;

  const BrandLogo({
    super.key,
    this.spec = const LogoSpec(),
    this.variant = LogoVariant.stacked,
    this.surface = LogoSurface.light,
  });

  @override
  Widget build(BuildContext context) {
    final painter = _LogoPainter(spec, variant, surface);
    return Semantics(
      label: 'whatsinstore',
      textDirection: TextDirection.ltr,
      image: true,
      child: FittedBox(
        child: CustomPaint(size: painter.intrinsicSize, painter: painter),
      ),
    );
  }
}

/// Lays logos out at a reference font size; [BrandLogo] scales the result.
class _LogoPainter extends CustomPainter {
  static const _fontSize = StackedLayout.fontSize;

  final LogoSpec spec;
  final LogoVariant variant;
  final LogoSurface surface;
  late final Size intrinsicSize = _layout(null);

  _LogoPainter(this.spec, this.variant, this.surface);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / intrinsicSize.width);
    _layout(canvas);
  }

  /// Computes the logo's size and, given a canvas, paints it.
  Size _layout(Canvas? canvas) {
    switch (variant) {
      case LogoVariant.icon:
      case LogoVariant.search:
        final body = variant == LogoVariant.icon ? spec.pin : spec.magnifier;
        final b = body.outline().getBounds();
        const r = 100.0;
        if (canvas != null) {
          paintMark(
            canvas,
            body: body,
            spec: spec,
            centre: -b.topLeft * r,
            radius: r,
            surface: surface,
          );
        }
        return b.size * r;

      case LogoVariant.stacked:
      case LogoVariant.horizontal:
        final colors = LogoColors.of(spec.palette, surface);
        final word = spec.wordmark.layout(
          _fontSize,
          letters: colors.letters,
          period: colors.period,
        );
        try {
          return variant == LogoVariant.stacked
              ? _stacked(canvas, word)
              : _horizontal(canvas, word);
        } finally {
          word.dispose();
        }
    }
  }

  Size _stacked(Canvas? canvas, WordmarkLayout word) {
    final layout = StackedLayout(spec, word);
    if (canvas != null) layout.paint(canvas, surface: surface);
    return layout.size;
  }

  Size _horizontal(Canvas? canvas, WordmarkLayout word) {
    final pin = spec.pin;
    final b = pin.outline().getBounds();
    final r = spec.horizontalIconSize * _fontSize / b.height;
    final iconSize = b.size * r;
    final gap = spec.horizontalGap * _fontSize;
    // Centre the pin on the letters' ink (ascender to baseline), not the box.
    final inkCentre = word.baseline - 0.36 * _fontSize;
    final iconTop = inkCentre - iconSize.height / 2;
    final top = math.min(0.0, iconTop);
    final height = math.max(iconTop + iconSize.height, word.size.height) - top;
    if (canvas != null) {
      paintMark(
        canvas,
        body: pin,
        spec: spec,
        centre: Offset(iconSize.width / 2, iconTop - top - b.top * r),
        radius: r,
        surface: surface,
      );
      word.paint(canvas, Offset(iconSize.width + gap, -top));
    }
    return Size(iconSize.width + gap + word.size.width, height);
  }

  @override
  bool shouldRepaint(_LogoPainter old) =>
      old.spec != spec || old.variant != variant || old.surface != surface;
}

/// Where everything sits in the primary stacked logo, at [fontSize]. The
/// splash animation ends on exactly this layout.
class StackedLayout {
  static const fontSize = 100.0;

  final LogoSpec spec;
  final WordmarkLayout word;

  /// Centre and outer radius of the pin's head.
  late final Offset pinCentre;
  late final double pinRadius;

  /// Top-left of the wordmark.
  late final Offset wordOffset;

  late final Size size;

  StackedLayout(this.spec, this.word) {
    final b = spec.pin.outline().getBounds();
    pinRadius = spec.stackedIconSize * fontSize / b.width;
    final iconHeight = b.height * pinRadius;
    final width = math.max(b.width * pinRadius, word.size.width);
    pinCentre = Offset(width / 2, -b.top * pinRadius);
    wordOffset = Offset(
      (width - word.size.width) / 2,
      iconHeight + spec.stackedGap * fontSize,
    );
    // The wordmark has no descenders, so the logo ends just below the
    // baseline (leaving room for round letters' overshoot), not at the
    // bottom of the text box. Anything placed under it sits right under it.
    size = Size(width, wordOffset.dy + word.baseline + 0.03 * fontSize);
  }

  /// Paints the logo. [word] must have been laid out in [surface]'s colours.
  void paint(Canvas canvas, {LogoSurface surface = LogoSurface.light}) {
    paintMark(
      canvas,
      body: spec.pin,
      spec: spec,
      centre: pinCentre,
      radius: pinRadius,
      surface: surface,
    );
    word.paint(canvas, wordOffset);
  }
}
