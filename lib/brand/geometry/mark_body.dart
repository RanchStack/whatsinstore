import 'dart:math' as math;
import 'dart:ui';

/// The indigo body shared by the magnifying glass and the location pin.
///
/// Both are one shape: a circle of radius 1 centred at the origin, with a
/// white circular interior, plus one *appendage* — the magnifier's handle or
/// the pin's point. Because both marks are values of [MarkBody], the splash
/// can morph one into the other with [MarkBody.lerp] instead of a crossfade.
///
/// Coordinates are y-down. Angles are radians, measured from +x toward +y,
/// so `pi / 2` points straight down.
class MarkBody {
  /// Radius of the white interior; ring thickness is `1 - innerRadius`.
  final double innerRadius;

  /// Direction from the centre to the appendage's tip.
  final double angle;

  /// Half-angle, either side of [angle], where the appendage leaves the circle.
  final double spread;

  /// Distance from the centre to the appendage's tip.
  final double reach;

  /// Radius of the rounded tip (the handle's end cap, or the pin's point).
  final double tipRadius;

  /// How far the sides bow outward near the circle, as a fraction of their
  /// length. 0 is nearly straight.
  final double bulge;

  /// Direction the sides leave the circle: 1 follows the circle's tangent
  /// (a pin's smooth shoulder), 0 runs parallel to [angle] (a straight handle).
  final double tangentBlend;

  const MarkBody({
    required this.innerRadius,
    required this.angle,
    required this.spread,
    required this.reach,
    required this.tipRadius,
    required this.bulge,
    required this.tangentBlend,
  });

  /// A symmetric location pin pointing down, ending in a round tip.
  ///
  /// [length] is centre-to-tip. At [curvature] 0 the sides are straight lines
  /// tangent to both the head and the tip; higher values leave the head
  /// further up its side, so the sides bow outward into a fuller teardrop.
  factory MarkBody.pin({
    double thickness = 0.30,
    double length = 1.72,
    double curvature = 0.38,
    double tipRadius = 0.22,
  }) {
    final reach = math.max(length, 1.15);
    final tipR = tipRadius.clamp(0.001, 0.9);
    // Where a straight line tangent to both circles touches the head.
    final tangent = math.acos(((1 - tipR) / (reach - tipR)).clamp(-1.0, 1.0));
    return MarkBody(
      innerRadius: 1 - thickness,
      angle: math.pi / 2,
      spread: math.min(tangent + curvature * 0.6, math.pi * 0.95),
      reach: reach,
      tipRadius: tipR,
      bulge: 0.35,
      tangentBlend: 1,
    );
  }

  /// A magnifying glass whose straight handle points down and to the right.
  /// The ring shares [thickness] with the pin so the lens can become its head.
  factory MarkBody.magnifier({
    double thickness = 0.30,
    double handleWidth = 0.44,
    double handleLength = 2.15,
    double handleAngle = math.pi / 4,
  }) {
    final half = (handleWidth / 2).clamp(0.05, 0.9);
    return MarkBody(
      innerRadius: 1 - thickness,
      angle: handleAngle,
      spread: math.asin(half),
      reach: handleLength,
      tipRadius: half,
      bulge: 0.3,
      tangentBlend: 0,
    );
  }

  static MarkBody lerp(MarkBody a, MarkBody b, double t) {
    double l(double x, double y) => x + (y - x) * t;
    return MarkBody(
      innerRadius: l(a.innerRadius, b.innerRadius),
      angle: l(a.angle, b.angle),
      spread: l(a.spread, b.spread),
      reach: l(a.reach, b.reach),
      tipRadius: l(a.tipRadius, b.tipRadius),
      bulge: l(a.bulge, b.bulge),
      tangentBlend: l(a.tangentBlend, b.tangentBlend),
    );
  }

  /// The white interior, centred at the origin.
  Rect get interior =>
      Rect.fromCircle(center: Offset.zero, radius: innerRadius);

  /// The solid outline (circle ∪ appendage), without the interior cut out.
  Path outline() {
    final circle =
        Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: 1));
    return Path.combine(PathOperation.union, circle, _appendage());
  }

  /// The indigo ring and appendage, with the interior cut out.
  Path body() => Path.combine(
    PathOperation.difference,
    outline(),
    Path()..addOval(interior),
  );

  Path _appendage() {
    final u = Offset(math.cos(angle), math.sin(angle));
    final n = Offset(-u.dy, u.dx);
    final tipR = tipRadius.clamp(0.001, reach);
    final tipCentre = u * (reach - tipR);

    // Where the sides leave the circle; p1 is on the +n side.
    final a1 = angle + spread, a2 = angle - spread;
    final p1 = Offset(math.cos(a1), math.sin(a1));
    final p2 = Offset(math.cos(a2), math.sin(a2));

    // Each side meets the round tip tangentially, arriving along the line
    // tangent to both the head and the tip (a pin) or parallel to the axis
    // (a handle), so the end is smooth with no pinch. `side` is +1 for the
    // +n side, -1 for the other.
    final c = reach - tipR;
    final tangentAngle = math.acos(((1 - tipR) / c).clamp(-1.0, 1.0));
    final psi = math.pi / 2 + (tangentAngle - math.pi / 2) * tangentBlend;
    ({Offset arrive, Offset touch}) meet(Offset _, double side) {
      final normal = u * math.cos(psi) + n * (side * math.sin(psi));
      final arrive = u * math.sin(psi) - n * (side * math.cos(psi));
      return (arrive: arrive, touch: tipCentre + normal * tipR);
    }

    final m1 = meet(p1, 1), m2 = meet(p2, -1);
    final t1 = m1.touch, t2 = m2.touch;

    // Leaving directions: blend between the axis and the circle's tangent.
    Offset leave(Offset tangent) {
      final d = Offset.lerp(u, tangent, tangentBlend)!;
      return d / d.distance;
    }

    final d1 = leave(Offset(math.sin(a1), -math.cos(a1)));
    final d2 = leave(Offset(-math.sin(a2), math.cos(a2)));
    final len1 = (t1 - p1).distance, len2 = (t2 - p2).distance;
    const settle = 0.3;

    // The cap: from t2's angle round through the tip to t1's.
    final start = (t2 - tipCentre).direction;
    var sweep = (t1 - tipCentre).direction - start;
    while (sweep <= 0) {
      sweep += 2 * math.pi;
    }

    return Path()
      ..moveTo(0, 0)
      ..lineTo(p2.dx, p2.dy)
      ..cubicTo(
        p2.dx + d2.dx * len2 * bulge,
        p2.dy + d2.dy * len2 * bulge,
        t2.dx - m2.arrive.dx * len2 * settle,
        t2.dy - m2.arrive.dy * len2 * settle,
        t2.dx,
        t2.dy,
      )
      ..arcTo(
        Rect.fromCircle(center: tipCentre, radius: tipR),
        start,
        sweep,
        false,
      )
      ..cubicTo(
        t1.dx - m1.arrive.dx * len1 * settle,
        t1.dy - m1.arrive.dy * len1 * settle,
        p1.dx + d1.dx * len1 * bulge,
        p1.dy + d1.dy * len1 * bulge,
        p1.dx,
        p1.dy,
      )
      ..close();
  }
}
