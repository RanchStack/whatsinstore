import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whats_in_store_app/brand/brand_palette.dart';
import 'package:whats_in_store_app/brand/geometry/mark_body.dart';
import 'package:whats_in_store_app/brand/logo.dart';

void main() {
  test('the pin is vertically symmetrical', () {
    final b = const LogoSpec().pin.outline().getBounds();
    expect(b.left, closeTo(-b.right, 1e-3));
    expect(b.top, closeTo(-1, 1e-3));
  });

  test(
    'magnifier and pin share the lens, so the morph keeps the bag inside',
    () {
      const spec = LogoSpec();
      for (final t in [0.0, 0.25, 0.5, 0.75, 1.0]) {
        final m = MarkBody.lerp(spec.magnifier, spec.pin, t);
        expect(m.innerRadius, spec.pin.innerRadius);
        expect(m.outline().contains(Offset.zero), isTrue);
      }
      expect(spec.magnifier.angle, math.pi / 4);
    },
  );

  test('on indigo, the pin and bag are white', () {
    const p = BrandPalette();
    final c = LogoColors.of(p, LogoSurface.indigo);
    expect(c.pin, p.white);
    expect(c.interior, p.indigo);
    expect(c.bag, p.white);
    expect(c.letters, p.white);
    expect(c.period, p.yellow);
  });

  test('the app icon is indigo only, on white', () {
    const p = BrandPalette();
    final c = LogoColors.of(p, LogoSurface.lightMono);
    expect([c.pin, c.bag], everyElement(p.indigo));
    expect([c.interior, c.bagDots], everyElement(p.white));
  });

  testWidgets('every logo variant renders', (tester) async {
    for (final v in LogoVariant.values) {
      await tester.pumpWidget(
        Center(
          child: SizedBox(
            width: 300,
            height: 200,
            child: BrandLogo(variant: v, surface: LogoSurface.indigo),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    }
  });
}
