import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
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

  testWidgets('every logo variant renders', (tester) async {
    for (final v in LogoVariant.values) {
      await tester.pumpWidget(
        Center(
          child: SizedBox(
            width: 300,
            height: 200,
            child: BrandLogo(variant: v),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    }
  });
}
