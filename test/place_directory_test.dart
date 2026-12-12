import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:whats_in_store_app/models/city.dart';
import 'package:whats_in_store_app/providers/location_provider.dart';
import 'package:whats_in_store_app/theme.dart';
import 'package:whats_in_store_app/utils/geo.dart';
import 'package:whats_in_store_app/utils/place_directory.dart';
import 'package:whats_in_store_app/widgets/location_sheet.dart';

import 'location_fakes.dart';

City _place(
  String name,
  String province, [
  double lat = 53,
  double lng = -113,
]) => City(name: name, province: province, centre: GeoPoint(lat, lng));

/// Biggest first, as the bundled list is.
final _sample = PlaceDirectory([
  _place('Edmonton', 'AB', 53.55, -113.47),
  _place('Saint-Jérôme', 'QC'),
  _place('St. Albert', 'AB', 53.63, -113.63),
  _place('Sherwood Park', 'AB'),
  _place('Stony Plain', 'AB'),
  _place('Edson', 'AB'),
  _place('Fort Saskatchewan', 'AB'),
]);

void main() {
  test('suggests places as people type', () {
    List<String> names(String q) => [for (final c in _sample.search(q)) c.name];
    expect(names('edm'), ['Edmonton']);
    expect(names('Ed'), ['Edmonton', 'Edson']);
    expect(names('st'), ['Saint-Jérôme', 'St. Albert', 'Stony Plain']);
    expect(names('st alb'), ['St. Albert']);
    expect(names('saint albert'), ['St. Albert']);
    expect(names('jerome'), ['Saint-Jérôme']);
    expect(names('sask'), ['Fort Saskatchewan'], reason: 'a later word');
    expect(names(''), isEmpty);
    expect(names('zzz'), isEmpty);
  });

  test('the bundled list loads and has Edmonton', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final directory = await PlaceDirectory.load();
    expect(directory.places.length, greaterThan(1000));
    final edmonton = directory.search('Edmonton').first;
    expect(edmonton.label, 'Edmonton, AB');
    expect(edmonton.centre.kmTo(const GeoPoint(53.55, -113.47)), lessThan(10));
  });

  testWidgets('typing in the sheet suggests places and picks one', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final location = LocationProvider(locator: FakeLocator());
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: location,
        child: MaterialApp(
          theme: buildTheme(),
          home: Scaffold(
            body: LocationSheet(cities: const [], directory: _sample),
          ),
        ),
      ),
    );
    await tester.enterText(find.byKey(const ValueKey('city_search')), 'st a');
    await tester.pumpAndSettle();
    expect(find.text('St. Albert, AB'), findsOneWidget);
    expect(find.text('Edmonton, AB'), findsNothing);

    await tester.tap(find.text('St. Albert, AB'));
    await tester.pumpAndSettle();
    expect(location.label, 'St. Albert · 25 km');
    expect(location.area!.centre, const GeoPoint(53.63, -113.63));
    expect(find.text('How far from St. Albert'), findsOneWidget);
  });
}
