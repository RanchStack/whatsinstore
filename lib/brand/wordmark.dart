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
  final double _tracking;

  WordmarkLayout._(
    WordmarkStyle style,
    double fontSize,
    Color letters,
    Color period,
  ) : _tracking = style.letterSpacing * fontSize,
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

  /// Distance from the top to the alphabetic baseline.
  double get baseline =>
      _painter.computeDistanceToActualBaseline(TextBaseline.alphabetic);

  void paint(Canvas canvas, Offset topLeft) => _painter.paint(canvas, topLeft);

  void dispose() => _painter.dispose();
}
