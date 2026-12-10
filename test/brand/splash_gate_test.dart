import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whats_in_store_app/brand/splash/brand_splash.dart';
import 'package:whats_in_store_app/brand/splash/splash_timeline.dart';

class _Memory implements SplashMemory {
  DateTime? last;
  _Memory({int? daysAgo})
    : last =
          daysAgo == null
              ? null
              : DateTime.now().subtract(Duration(days: daysAgo));
  @override
  Future<DateTime?> lastIntro() async => last;
  @override
  Future<void> markIntro() async => last = DateTime.now();
}

Widget _app(
  SplashMemory memory, {
  SplashPolicy policy = const SplashPolicy(),
  bool reduceMotion = false,
  bool signedIn = false,
}) => MaterialApp(
  builder:
      (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: SplashGate(
          memory: memory,
          policy: policy,
          signedIn: signedIn,
          child: child!,
        ),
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
    expect(memory.last, isNotNull);

    await _advance(tester, const Duration(seconds: 5));
    expect(_splashShowing(tester), isTrue, reason: 'full version is ~6s');
    await _advance(tester, const Duration(milliseconds: 1500));
    expect(_splashShowing(tester), isFalse);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('later launches play the short version', (tester) async {
    await tester.pumpWidget(_app(_Memory(daysAgo: 1)));
    await tester.pump();
    await _advance(tester, const Duration(milliseconds: 1600));
    expect(_splashShowing(tester), isTrue, reason: 'short version is ~1.8s');
    await _advance(tester, const Duration(milliseconds: 900));
    expect(_splashShowing(tester), isFalse);
  });

  test('the intro repeats only when signed out and not seen in 30 days', () {
    final now = DateTime(2026, 12, 31);
    SplashMode? pick(int? daysAgo, {required bool signedIn}) =>
        const SplashPolicy().pick(
          lastIntro:
              daysAgo == null ? null : now.subtract(Duration(days: daysAgo)),
          signedIn: signedIn,
          now: now,
        );
    expect(pick(null, signedIn: false), SplashMode.full);
    expect(pick(null, signedIn: true), SplashMode.full);
    expect(pick(29, signedIn: false), SplashMode.short);
    expect(pick(30, signedIn: false), SplashMode.full);
    expect(pick(90, signedIn: true), SplashMode.short);
  });

  testWidgets('a returning signed-out user gets the intro again', (
    tester,
  ) async {
    final memory = _Memory(daysAgo: 45);
    await tester.pumpWidget(_app(memory));
    await tester.pump();
    await _advance(tester, const Duration(seconds: 5));
    expect(_splashShowing(tester), isTrue);
    expect(DateTime.now().difference(memory.last!).inDays, 0);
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
      _app(_Memory(daysAgo: 1), policy: const SplashPolicy(everyday: null)),
    );
    await tester.pump();
    expect(_splashShowing(tester), isFalse);
  });
}
