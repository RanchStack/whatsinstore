import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:whats_in_store_app/providers/location_provider.dart';
import 'package:whats_in_store_app/theme.dart';
import 'package:whats_in_store_app/utils/geo.dart';
import 'package:whats_in_store_app/widgets/location_sheet.dart';

import 'location_fakes.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('distances', () {
    test('Whyte Ave to Northgate is about 9 km', () {
      const northgate = GeoPoint(53.5985, -113.4920);
      expect(whyteAve.kmTo(northgate), closeTo(8.9, 0.2));
    });

    test('an area contains what is inside its circle only', () {
      const area = Area(whyteAve, 2);
      expect(area.contains(const GeoPoint(53.5182, -113.5010)), isTrue);
      expect(area.contains(const GeoPoint(53.5985, -113.4920)), isFalse);
    });

    test('formats distances for people', () {
      expect(formatDistance(0.34), '350 m');
      expect(formatDistance(1.23), '1.2 km');
      expect(formatDistance(5), '5 km');
      expect(formatDistance(14.4), '14 km');
    });
  });

  group('LocationProvider', () {
    test('uses the phone when allowed, and remembers it', () async {
      final provider = LocationProvider(locator: FakeLocator());
      expect(await provider.useDevice(), isNull);
      expect(provider.point, whyteAve);
      expect(provider.area, const Area(whyteAve, 10));
      expect(provider.label, 'Within 10 km');

      await provider.setRadius(5);
      final next = LocationProvider(locator: FakeLocator());
      await next.load();
      expect((next.mode, next.radiusKm), (LocationMode.device, 5.0));
      expect(next.point, whyteAve);
    });

    test('a refusal falls back to anywhere and says why', () async {
      final provider = LocationProvider(
        locator: FakeLocator(problem: LocationProblem.deniedForever),
      );
      expect(await provider.useDevice(), LocationProblem.deniedForever);
      expect(provider.mode, LocationMode.anywhere);
      expect(provider.area, isNull);
    });

    test('a city starts at 25 km, can change, and is remembered', () async {
      final provider = LocationProvider(locator: FakeLocator());
      await provider.useCity(edmonton);
      expect(provider.label, 'Edmonton · 25 km');
      expect(provider.area, Area(edmonton.centre, 25));

      // A city has its own distance, separate from the phone's.
      await provider.setRadius(10);
      expect(provider.area, Area(edmonton.centre, 10));

      final locator = FakeLocator();
      final next = LocationProvider(locator: locator);
      await next.load();
      expect(next.cityName, 'Edmonton');
      expect(next.radiusKm, 10);
      expect(locator.asked, 0, reason: 'a city never asks for permission');
    });
  });

  group('the location sheet', () {
    Future<LocationProvider> open(
      WidgetTester tester,
      FakeLocator locator,
    ) async {
      final provider = LocationProvider(locator: locator);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: provider,
          child: MaterialApp(
            theme: buildTheme(),
            home: const Scaffold(body: LocationChip()),
          ),
        ),
      );
      await tester.tap(find.byType(LocationChip));
      await tester.pumpAndSettle();
      return provider;
    }

    testWidgets('choosing a city', (tester) async {
      final provider = await open(tester, FakeLocator());
      // No Supabase in tests: no quick picks, but the city search is there.
      expect(find.byKey(const ValueKey('city_search')), findsOneWidget);
      await tester.tap(find.text('Anywhere').last);
      await tester.pumpAndSettle();
      expect(provider.mode, LocationMode.anywhere);
    });

    testWidgets('using the phone shows how far to search', (tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => LocationProvider(locator: FakeLocator()),
          child: MaterialApp(
            theme: buildTheme(),
            home: const Scaffold(body: LocationSheet(cities: [edmonton])),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Edmonton'), findsOneWidget);
      await tester.tap(find.text('My current location'));
      await tester.pumpAndSettle();
      expect(find.text('How far from you'), findsOneWidget);
      final provider = Provider.of<LocationProvider>(
        tester.element(find.byType(LocationSheet)),
        listen: false,
      );
      expect(find.text('Within 10 km'), findsOneWidget);

      // Dragging shows the distance but doesn't search until let go.
      final slider = tester.widget<Slider>(find.byType(Slider));
      slider.onChanged!(2);
      await tester.pump();
      expect(find.text('Within 5 km'), findsOneWidget);
      expect(provider.radiusKm, 10);
      slider.onChangeEnd!(2);
      await tester.pumpAndSettle();
      expect(provider.radiusKm, 5);
      expect(find.text('Within 5 km'), findsOneWidget);
    });

    testWidgets('when location is blocked it points to Settings', (
      tester,
    ) async {
      final locator = FakeLocator(problem: LocationProblem.deniedForever);
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => LocationProvider(locator: locator),
          child: MaterialApp(
            theme: buildTheme(),
            home: const Scaffold(body: LocationSheet(cities: [edmonton])),
          ),
        ),
      );
      await tester.tap(find.text('My current location'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Turn it on in Settings'), findsOneWidget);
      await tester.tap(find.text('Open Settings'));
      expect(locator.openedSettings, isTrue);
    });
  });
}
