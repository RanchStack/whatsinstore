import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:whats_in_store_app/brand/geometry/mark_body.dart';
import 'package:whats_in_store_app/brand/logo.dart';
import 'package:whats_in_store_app/brand/splash/splash_timeline.dart';
import 'package:whats_in_store_app/brand/wordmark.dart';

/// Draws any moment of the splash animation. A frame is a pure function of
/// time, so playback, scrubbing and slow motion only change which time is
/// painted.
///
/// Everything is laid out on the primary stacked logo ([StackedLayout]) with
/// padding around it for the magnifier's travels, so the logo stays centred
/// and the last frame is the static logo exactly. All marks come from the
/// shared geometry: [MarkBody] for the magnifier → pin and
/// [LogoSpec.bag] for the bag.
class SplashScene {
  static const _f = StackedLayout.fontSize;
  static const _padX = 1.2 * _f;
  static const _padY = 1.1 * _f;

  // Lens sizes while scanning and once it has found the period.
  static const _scanRadius = 0.82 * _f;
  static const _focusRadius = 0.92 * _f;
  static const _scanZoom = 1.3;
  static const _focusZoom = 2.3;

  final LogoSpec spec;
  final SplashTimeline timeline;

  final WordmarkLayout _word;
  final WordmarkLayout _wordNoPeriod;
  late final StackedLayout _layout = StackedLayout(spec, _word);
  late final Rect _dot = _word.periodDot.shift(_layout.wordOffset);
  late final double _inkY = _layout.wordOffset.dy + _word.baseline - 0.36 * _f;
  // The box deepens to this gold as the lens zooms in on it.
  late final Color _shade = _darken(spec.palette.yellow, 0.76);

  SplashScene(this.spec, {this.timeline = const SplashTimeline()})
    : _word = spec.wordmark.layout(
        _f,
        letters: spec.palette.indigo,
        period: spec.palette.yellow,
      ),
      _wordNoPeriod = spec.wordmark.layout(
        _f,
        letters: spec.palette.indigo,
        period: const Color(0x00000000),
      );

  /// The frame's size; the stacked logo sits centred inside it.
  Size get size =>
      Size(_layout.size.width + 2 * _padX, _layout.size.height + 2 * _padY);

  /// Progress (0–1) of the final glide from the splash's own placement to
  /// the page's logo: the settle stage. Reduced motion skips the glide.
  double landing(SplashMode mode, double t) => switch (mode) {
    SplashMode.full => timeline.progress(SplashStage.settle, t),
    SplashMode.short => SplashTimeline.quick.progress(SplashStage.settle, t),
    SplashMode.still => 1,
  };

  /// Where the final stacked logo sits within [size].
  Rect get logoRect => Offset(_padX, _padY) & _layout.size;

  void dispose() {
    _word.dispose();
    _wordNoPeriod.dispose();
  }

  /// Length of the given version, in seconds.
  double duration(SplashMode mode) => switch (mode) {
    SplashMode.full => timeline.total,
    SplashMode.short => SplashTimeline.quick.total,
    SplashMode.still => 0.3,
  };

  /// Paints [mode] at [t] seconds into it.
  void paintMode(Canvas canvas, SplashMode mode, double t) {
    switch (mode) {
      case SplashMode.full:
        paint(canvas, t);
      case SplashMode.short:
        paint(canvas, t, SplashTimeline.quick);
      case SplashMode.still:
        final alpha = Curves.easeOut.transform((t / 0.3).clamp(0, 1));
        _withAlpha(canvas, alpha, () => paint(canvas, timeline.total));
    }
  }

  /// Paints the story at [t] seconds along [on] (the full [timeline] unless
  /// given).
  void paint(Canvas canvas, double t, [SplashTimeline? on]) {
    final tl = on ?? timeline;
    double p(SplashStage s) => tl.progress(s, t);

    canvas.save();
    canvas.translate(_padX, _padY);

    if (t >= tl.total) {
      _layout.paint(canvas);
      canvas.restore();
      return;
    }

    // Wordmark: fades and rises in. Its period is "taken" from the moment it
    // becomes the box until it pops back in as the magnifier lifts away.
    final appear = Curves.easeOutCubic.transform(p(SplashStage.wordmark));
    final periodTaken =
        t >= tl.start(SplashStage.reveal) && t < tl.end(SplashStage.lift);
    _withAlpha(canvas, appear, () {
      final word = periodTaken ? _wordNoPeriod : _word;
      word.paint(
        canvas,
        _layout.wordOffset + Offset(0, (1 - appear) * 0.08 * _f),
      );
    });
    if (periodTaken) {
      final back = _span(p(SplashStage.lift), 0.3, 0.85);
      if (back > 0) {
        canvas.drawCircle(
          _dot.center,
          _dot.width / 2 * Curves.easeOutBack.transform(back),
          Paint()..color = spec.palette.yellow,
        );
      }
    }

    if (t >= tl.start(SplashStage.scan)) _paintMark(canvas, tl, t, p);
    canvas.restore();
  }

  void _paintMark(
    Canvas canvas,
    SplashTimeline tl,
    double t,
    double Function(SplashStage) p,
  ) {
    final stage = tl.stageAt(t);
    // Starts clear of the "w" so the sweep covers every letter.
    final scanStart = Offset(_layout.wordOffset.dx - 0.5 * _f, _inkY);
    final scanEnd = Offset(_dot.center.dx, _inkY);

    // Where the lens is, how big, how much it magnifies, and its shape.
    var centre = _dot.center;
    var radius = _focusRadius;
    var zoom = _focusZoom;
    var body = spec.magnifier;
    var enter = 1.0;

    switch (stage) {
      case SplashStage.wordmark:
        return;
      case SplashStage.scan:
        final s = p(SplashStage.scan);
        enter = Curves.easeOut.transform(_span(s, 0, 0.18));
        final e = Curves.easeInOutCubic.transform(s);
        // A small, damped bob keeps the sweep playful rather than mechanical.
        final bob = math.sin(e * math.pi * 3) * 0.035 * _f * (1 - e);
        centre = Offset.lerp(scanStart, scanEnd, e)! + Offset(0, bob);
        radius = _scanRadius * (0.6 + 0.4 * enter);
        zoom = _scanZoom;
      case SplashStage.focus:
        final f = p(SplashStage.focus);
        centre =
            Offset.lerp(
              scanEnd,
              _dot.center,
              Curves.easeInOutCubic.transform(f),
            )!;
        // Pulls back a touch, then leans in: the moment of discovery.
        radius = _lerp(
          _scanRadius,
          _focusRadius,
          Curves.easeInOutBack.transform(f),
        );
        zoom = _lerp(_scanZoom, _focusZoom, Curves.easeInOutCubic.transform(f));
      case SplashStage.reveal:
      case SplashStage.open:
      case SplashStage.emerge:
        break;
      case SplashStage.lift:
        final e = Curves.easeInOutCubic.transform(p(SplashStage.lift));
        // Rises first, then glides over, overshooting the final spot slightly.
        final control = Offset(
          _lerp(_dot.center.dx, _layout.pinCentre.dx, 0.35),
          _layout.pinCentre.dy - 0.15 * _f,
        );
        centre = _bezier(_dot.center, control, _layout.pinCentre, e);
        radius = _lerp(_focusRadius, _layout.pinRadius, e);
      case SplashStage.morph:
        centre = _layout.pinCentre;
        radius = _layout.pinRadius;
        body = MarkBody.lerp(
          spec.magnifier,
          spec.pin,
          Curves.easeInOutCubic.transform(p(SplashStage.morph)),
        );
      case SplashStage.settle:
        // The finished logo holds still while the splash glides it into
        // place on the page (see [landing]).
        centre = _layout.pinCentre;
        radius = _layout.pinRadius;
        body = spec.pin;
    }

    // A thin white halo keeps the indigo magnifier legible over indigo
    // letters. It fades out as the pin forms, so the last frame has none.
    final halo = switch (stage) {
      SplashStage.morph => 1 - p(SplashStage.morph),
      SplashStage.settle => 0.0,
      _ => 1.0,
    };

    _withAlpha(canvas, enter, () {
      canvas.save();
      canvas.translate(centre.dx, centre.dy);
      canvas.scale(radius);
      if (halo > 0) {
        canvas.drawPath(
          body.outline(),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.16
            ..strokeJoin = StrokeJoin.round
            ..color = spec.palette.white.withValues(alpha: halo),
        );
      }
      canvas.drawPath(body.body(), Paint()..color = spec.palette.indigo);
      canvas.drawOval(body.interior, Paint()..color = spec.palette.white);
      canvas.save();
      canvas.clipPath(Path()..addOval(body.interior));
      _paintLensContent(canvas, tl, t, p, body, centre, radius, zoom);
      canvas.restore();
      canvas.restore();
    });
  }

  /// What the lens shows, in mark units (outer radius 1, centred).
  void _paintLensContent(
    Canvas canvas,
    SplashTimeline tl,
    double t,
    double Function(SplashStage) p,
    MarkBody body,
    Offset centre,
    double radius,
    double zoom,
  ) {
    final reveal = p(SplashStage.reveal);
    final open = p(SplashStage.open);
    final emerge = p(SplashStage.emerge);
    final inner = body.innerRadius;
    final bag = spec.bag;

    // 1. The magnified wordmark: a scaled copy, clipped to the lens. It fades
    //    away as the period becomes the box (or, in the short version, the bag).
    final change = tl.hasBox ? reveal : emerge;
    final lettersAlpha = 1 - Curves.easeIn.transform(_span(change, 0, 0.6));
    if (lettersAlpha > 0) {
      final word = t >= tl.start(SplashStage.reveal) ? _wordNoPeriod : _word;
      _withAlpha(canvas, lettersAlpha, () {
        canvas.save();
        canvas.scale(1 / radius);
        canvas.scale(zoom);
        canvas.translate(-centre.dx, -centre.dy);
        word.paint(canvas, _layout.wordOffset);
        canvas.restore();
      });
    }

    // 2. The box: grown from the magnified period, deepening to gold as the
    //    lens zooms in, so the bright bag stands out against it. Its flaps
    //    swing open (same gold), the bag rises out, then the flaps fold back
    //    and the box shrinks away in place behind the bag. Nothing slides,
    //    fades or changes colour.
    if (tl.hasBox && t >= tl.start(SplashStage.reveal) && emerge < 1) {
      const boxW = 0.74, boxH = 0.56, boxY = 0.26;
      final g = Curves.easeInOutCubic.transform(reveal);
      final dotR = _dot.width / 2 * zoom / radius;
      final box = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(0, _lerp(0, boxY, g)),
          width: _lerp(2 * dotR, boxW, g),
          height: _lerp(2 * dotR, boxH, g),
        ),
        Radius.circular(_lerp(dotR, boxW * 0.08, g)),
      );
      final gold = Color.lerp(spec.palette.yellow, _shade, g)!;
      // Choreography: the bag pops up clear of the box (0–45%), the flaps
      // fold back and the box shrinks away beneath it (20–70%), then the bag
      // settles into place at full size (55–100%). The bag and box never
      // overlap while the box is going, so nothing is covered or swapped.
      final shrink = 1 - Curves.easeIn.transform(_span(emerge, 0.35, 0.7));
      final fold = Curves.easeIn.transform(_span(emerge, 0.2, 0.45));

      // 3. The bag starts smaller and hidden inside the box (behind its
      //    front, clipped at its base), rises out, then settles and grows.
      if (t >= tl.start(SplashStage.emerge)) {
        final parts = bag.parts(centre: Offset.zero, radius: inner);
        final finalY = bag.offsetY * inner;
        final group = parts.body.height + parts.rise + parts.stroke / 2;
        const inside = 0.62;
        final hiddenY = box.top + 0.04 + group * inside / 2;
        final outY = box.top - 0.04 - group * inside / 2;
        final settle = Curves.easeInOutCubic.transform(_span(emerge, 0.55, 1));
        final y = _lerp(
          _lerp(
            hiddenY,
            outY,
            Curves.easeOutCubic.transform(_span(emerge, 0, 0.45)),
          ),
          finalY,
          settle,
        );
        final scale = _lerp(inside, 1, settle);
        canvas.save();
        if (shrink > 0) canvas.clipRect(Rect.fromLTRB(-2, -2, 2, box.bottom));
        canvas.translate(0, y);
        canvas.scale(scale);
        canvas.translate(0, -finalY);
        bag.paint(
          canvas,
          centre: Offset.zero,
          radius: inner,
          fill: spec.palette.yellow,
          detail: spec.palette.white,
        );
        canvas.restore();
      }

      if (shrink > 0) {
        canvas.save();
        canvas.translate(0, box.bottom);
        canvas.scale(shrink);
        canvas.translate(0, -box.bottom);
        final paint = Paint()..color = gold;
        if (open > 0 && fold < 1) {
          final angle = Curves.easeOutBack.transform(open) * 2.25;
          final lid = boxH * 0.28 * (1 - fold);
          for (final side in [-1.0, 1.0]) {
            canvas.save();
            canvas.translate(side * box.width / 2, box.top);
            canvas.rotate(side * angle);
            final along = -side * box.width / 2 * (1 - fold);
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                Rect.fromLTRB(math.min(0, along), 0, math.max(0, along), lid),
                Radius.circular(lid * 0.25),
              ),
              paint,
            );
            canvas.restore();
          }
        }
        canvas.drawRRect(box, paint);
        canvas.restore();
      }
    } else if (t >= tl.start(SplashStage.emerge) && emerge < 1) {
      // Short version: the magnified period swells straight into the bag.
      final parts = bag.parts(centre: Offset.zero, radius: inner);
      final dotR = _dot.width / 2 * zoom / radius;
      final dot = RRect.fromRectAndRadius(
        Rect.fromCircle(center: Offset.zero, radius: dotR),
        Radius.circular(dotR),
      );
      final grow = Curves.easeOutBack.transform(_span(emerge, 0.35, 1));
      if (grow > 0) {
        parts.paintHandle(canvas, spec.palette.yellow, grow: grow);
      }
      canvas.drawRRect(
        RRect.lerp(
          dot,
          parts.body,
          Curves.easeOutCubic.transform(_span(emerge, 0, 0.8)),
        )!,
        Paint()..color = spec.palette.yellow,
      );
      parts.paintDots(canvas, spec.palette.white, scale: _span(emerge, 0.6, 1));
    } else if (t >= tl.end(SplashStage.emerge)) {
      bag.paint(
        canvas,
        centre: Offset.zero,
        radius: inner,
        fill: spec.palette.yellow,
        detail: spec.palette.white,
      );
    }

    // 4. A small, restrained sparkle as the bag comes out: two stars that
    //    twinkle in turn and linger into the lift.
    final sparkStart =
        tl.start(SplashStage.emerge) +
        0.4 * tl.durations[SplashStage.emerge.index];
    final sparkEnd =
        tl.start(SplashStage.lift) + 0.6 * tl.durations[SplashStage.lift.index];
    final spark = _span(t, sparkStart, sparkEnd);
    if (spark > 0 && spark < 1) {
      final paint = Paint()..color = spec.palette.yellow;
      final first = math.sin(math.pi * _span(spark, 0, 0.75));
      final second = math.sin(math.pi * _span(spark, 0.25, 1));
      _star(
        canvas,
        Offset(0.44 * inner / 0.76, -0.40 * inner / 0.76),
        0.13 * first,
        paint,
      );
      _star(
        canvas,
        Offset(-0.46 * inner / 0.76, -0.12 * inner / 0.76),
        0.08 * second,
        paint,
      );
    }
  }

  /// A soft four-pointed star.
  static void _star(Canvas canvas, Offset c, double r, Paint paint) {
    if (r <= 0) return;
    final path = Path()..moveTo(c.dx, c.dy - r);
    for (var i = 0; i < 4; i++) {
      final a = -math.pi / 2 + (i + 1) * math.pi / 2;
      final end = c + Offset(math.cos(a), math.sin(a)) * r;
      path.quadraticBezierTo(c.dx, c.dy, end.dx, end.dy);
    }
    canvas.drawPath(path..close(), paint);
  }

  static void _withAlpha(Canvas canvas, double alpha, void Function() draw) {
    if (alpha <= 0) return;
    if (alpha >= 1) return draw();
    canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, alpha));
    draw();
    canvas.restore();
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;

  /// [x] remapped from [a, b] to [0, 1], clamped.
  static double _span(double x, double a, double b) =>
      ((x - a) / (b - a)).clamp(0.0, 1.0);

  static Offset _bezier(Offset a, Offset c, Offset b, double t) {
    final u = 1 - t;
    return a * (u * u) + c * (2 * u * t) + b * (t * t);
  }

  static Color _darken(Color c, double factor) {
    final hsl = HSLColor.fromColor(c);
    return hsl.withLightness((hsl.lightness * factor).clamp(0, 1)).toColor();
  }
}
