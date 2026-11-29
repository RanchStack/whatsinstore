import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whats_in_store_app/brand/splash/brand_splash.dart';

class _Memory implements SplashMemory {
  bool seen;
  _Memory({this.seen = false});
  @override
  Future<bool> hasSeenFull() async => seen;
  @override
  Future<void> markSeenFull() async => seen = true;
}

Widget _app(
  SplashMemory memory, {
  SplashPolicy policy = const SplashPolicy(),
  bool reduceMotion = false,
}) => MaterialApp(
  builder:
      (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: SplashGate(memory: memory, policy: policy, child: child!),
      ),
  home: const Text('home'),
);

/// Advances time in 50ms frames, as a real device would.
Future<void> _advance(WidgetTester tester, Duration d) async {
  for (var t = 0; t < d.inMilliseconds; t += 50) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

bool _splashShowing(WidgetTester tester) =>
    find.bySemanticsLabel('whatsinstore').evaluate().isNotEmpty;

void main() {
  testWidgets('first launch plays the full version, then remembers it', (
    tester,
  ) async {
    final memory = _Memory();
    await tester.pumpWidget(_app(memory));
    await tester.pump();
    // The app is built underneath from the start, so loading isn't delayed.
    expect(find.text('home', skipOffstage: false), findsOneWidget);
    expect(_splashShowing(tester), isTrue);
    expect(memory.seen, isTrue);

    await _advance(tester, const Duration(seconds: 5));
    expect(_splashShowing(tester), isTrue, reason: 'full version is ~6s');
    await _advance(tester, const Duration(milliseconds: 1500));
    expect(_splashShowing(tester), isFalse);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('later launches play the short version', (tester) async {
    await tester.pumpWidget(_app(_Memory(seen: true)));
    await tester.pump();
    await _advance(tester, const Duration(milliseconds: 1500));
    expect(_splashShowing(tester), isTrue, reason: 'short version is ~1.75s');
    await _advance(tester, const Duration(milliseconds: 700));
    expect(_splashShowing(tester), isFalse);
  });

  testWidgets('reduced motion gets the still logo, briefly', (tester) async {
    await tester.pumpWidget(_app(_Memory(), reduceMotion: true));
    await tester.pump();
    expect(_splashShowing(tester), isTrue);
    await _advance(tester, const Duration(milliseconds: 750));
    expect(_splashShowing(tester), isFalse);
  });

  testWidgets('tapping skips it', (tester) async {
    await tester.pumpWidget(_app(_Memory()));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('whatsinstore'));
    await tester.pumpAndSettle();
    expect(_splashShowing(tester), isFalse);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('a null policy shows no splash', (tester) async {
    await tester.pumpWidget(
      _app(
        _Memory(seen: true),
        policy: const SplashPolicy(laterLaunches: null),
      ),
    );
    await tester.pump();
    expect(_splashShowing(tester), isFalse);
  });
}
