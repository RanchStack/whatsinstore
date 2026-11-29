import 'package:flutter/painting.dart';

/// How the wordmark is set: always the lowercase `whatsinstore`, in Nunito,
/// with a golden trailing period.
class WordmarkStyle {
  static const text = 'whatsinstore';
  static const fontFamily = 'Nunito';

  /// Variable font weight (Nunito covers 200–1000).
  final double weight;

  /// Tracking in em.
  final double letterSpacing;

  const WordmarkStyle({this.weight = 800, this.letterSpacing = -0.055});

  WordmarkStyle copyWith({double? weight, double? letterSpacing}) =>
      WordmarkStyle(
        weight: weight ?? this.weight,
        letterSpacing: letterSpacing ?? this.letterSpacing,
      );

  TextStyle textStyle(double fontSize, Color color) => TextStyle(
    fontFamily: fontFamily,
    fontSize: fontSize,
    fontWeight: FontWeight.values[((weight / 100).round() - 1).clamp(0, 8)],
    fontVariations: [FontVariation.weight(weight)],
    letterSpacing: letterSpacing * fontSize,
    height: 1,
    color: color,
  );

  /// Lays the wordmark out at [fontSize]. Dispose the result when done.
  WordmarkLayout layout(
    double fontSize, {
    required Color letters,
    required Color period,
  }) => WordmarkLayout._(this, fontSize, letters, period);
}

/// A laid-out wordmark: its visual size and where the golden period sits.
class WordmarkLayout {
  final TextPainter _painter;
  final double _fontSize;
  final double _weight;
  final double _tracking;

  WordmarkLayout._(
    WordmarkStyle style,
    double fontSize,
    Color letters,
    Color period,
  ) : _fontSize = fontSize,
      _weight = style.weight,
      _tracking = style.letterSpacing * fontSize,
      _painter = TextPainter(
        textDirection: TextDirection.ltr,
        text: TextSpan(
          style: style.textStyle(fontSize, letters),
          children: [
            const TextSpan(text: WordmarkStyle.text),
            TextSpan(text: '.', style: TextStyle(color: period)),
          ],
        ),
      )..layout();

  /// Visual size: the trailing tracking after the period is not counted, so
  /// the wordmark centres on its ink rather than its advance.
  Size get size => Size(_painter.width - _tracking, _painter.height);

  /// The period's advance box, relative to the wordmark's top-left.
  Rect get periodBox {
    const end = WordmarkStyle.text.length;
    final box =
        _painter
            .getBoxesForSelection(
              const TextSelection(baseOffset: end, extentOffset: end + 1),
            )
            .first;
    return Rect.fromLTRB(box.left, box.top, box.right - _tracking, box.bottom);
  }

  /// The golden period's dot, relative to the wordmark's top-left. The splash
  /// draws this circle in place of the glyph while the period is "taken";
  /// it matches Nunito's round period within a pixel at any size.
  Rect get periodDot {
    final box = periodBox;
    final d = _interpolate(_dotDiameter) * _fontSize;
    final cy = baseline - _interpolate(_dotLift) * _fontSize;
    return Rect.fromCircle(center: Offset(box.center.dx, cy), radius: d / 2);
  }

  // Nunito's period, measured by rasterising the glyph (in em, by weight).
  static const _weights = [600.0, 700.0, 800.0, 900.0, 1000.0];
  static const _dotDiameter = [0.1275, 0.1488, 0.17, 0.1938, 0.2213];
  static const _dotLift = [0.0600, 0.0700, 0.0812, 0.0925, 0.1050];

  double _interpolate(List<double> values) {
    final w = _weight.clamp(_weights.first, _weights.last);
    var i = 0;
    while (i < _weights.length - 2 && w > _weights[i + 1]) {
      i++;
    }
    final t = (w - _weights[i]) / (_weights[i + 1] - _weights[i]);
    return values[i] + (values[i + 1] - values[i]) * t;
  }

  /// Distance from the top to the alphabetic baseline.
  double get baseline =>
      _painter.computeDistanceToActualBaseline(TextBaseline.alphabetic);

  void paint(Canvas canvas, Offset topLeft) => _painter.paint(canvas, topLeft);

  void dispose() => _painter.dispose();
}
