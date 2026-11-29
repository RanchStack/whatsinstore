import 'dart:ui';

/// The golden retail paper bag: a rectangular body, a curved handle and two
/// white dots where the handle attaches (which keep it from reading as a
/// padlock).
///
/// Sizes are fractions so the bag scales with whatever holds it: [size] is the
/// body width relative to the container's diameter, the rest are relative to
/// the body width. The same geometry is used by the static logo, the search
/// symbol and every stage of the splash.
class ShoppingBag {
  /// Body width as a fraction of the container's diameter.
  final double size;

  /// Body height / body width.
  final double aspect;

  /// Body corner radius, relative to body width.
  final double cornerRadius;

  /// Vertical offset of the whole bag (handle included) from the container's
  /// centre, relative to the container's radius. Positive is down.
  final double offsetY;

  /// Distance between the two attachment points, relative to body width.
  final double handleSpan;

  /// How far the handle rises above the body, relative to body width.
  final double handleHeight;

  /// Handle stroke thickness, relative to body width.
  final double handleStroke;

  /// Attachment dot radius, relative to body width.
  final double dotRadius;

  /// How far below the top edge the dots sit, relative to body width.
  final double dotInset;

  const ShoppingBag({
    this.size = 0.56,
    this.aspect = 0.84,
    this.cornerRadius = 0.09,
    this.offsetY = -0.105,
    this.handleSpan = 0.493,
    this.handleHeight = 0.30,
    this.handleStroke = 0.095,
    this.dotRadius = 0.055,
    this.dotInset = 0.16,
  });

  ShoppingBag copyWith({
    double? size,
    double? aspect,
    double? cornerRadius,
    double? offsetY,
    double? handleSpan,
    double? handleHeight,
    double? handleStroke,
    double? dotRadius,
    double? dotInset,
  }) => ShoppingBag(
    size: size ?? this.size,
    aspect: aspect ?? this.aspect,
    cornerRadius: cornerRadius ?? this.cornerRadius,
    offsetY: offsetY ?? this.offsetY,
    handleSpan: handleSpan ?? this.handleSpan,
    handleHeight: handleHeight ?? this.handleHeight,
    handleStroke: handleStroke ?? this.handleStroke,
    dotRadius: dotRadius ?? this.dotRadius,
    dotInset: dotInset ?? this.dotInset,
  );

  /// Paints the bag centred in a circular container of [radius] at [centre].
  void paint(
    Canvas canvas, {
    required Offset centre,
    required double radius,
    required Color fill,
    required Color detail,
  }) {
    final w = size * 2 * radius;
    final h = w * aspect;
    final stroke = handleStroke * w;
    final rise = handleHeight * w;
    // Centre the visual group (handle top to body bottom) on the offset.
    final groupHeight = h + rise + stroke / 2;
    final top =
        centre.dy + offsetY * radius - groupHeight / 2 + rise + stroke / 2;
    final dotY = top + dotInset * w;
    final hx = handleSpan * w / 2;

    // The handle: a cubic arch whose peak sits `rise` above the top edge.
    final peak = top - rise;
    final ctrl = (4 * peak - dotY) / 3;
    final handle =
        Path()
          ..moveTo(centre.dx - hx, dotY)
          ..cubicTo(
            centre.dx - hx,
            ctrl,
            centre.dx + hx,
            ctrl,
            centre.dx + hx,
            dotY,
          );
    canvas.drawPath(
      handle,
      Paint()
        ..color = fill
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(centre.dx - w / 2, top, w, h),
        Radius.circular(cornerRadius * w),
      ),
      Paint()..color = fill,
    );

    final dot = Paint()..color = detail;
    canvas.drawCircle(Offset(centre.dx - hx, dotY), dotRadius * w, dot);
    canvas.drawCircle(Offset(centre.dx + hx, dotY), dotRadius * w, dot);
  }
}
