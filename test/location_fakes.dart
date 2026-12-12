import 'package:whats_in_store_app/models/city.dart';
import 'package:whats_in_store_app/providers/location_provider.dart';
import 'package:whats_in_store_app/utils/geo.dart';

/// Whyte Ave, Edmonton.
const whyteAve = GeoPoint(53.5182, -113.4990);

const edmonton = City(
  name: 'Edmonton',
  centre: GeoPoint(53.53, -113.51),
  storeCount: 6,
);

/// A phone that says yes (or [problem]) and is at [point].
class FakeLocator implements Locator {
  final LocationProblem? problem;
  final GeoPoint? point;
  int asked = 0;
  bool openedSettings = false;

  FakeLocator({this.problem, this.point = whyteAve});

  @override
  Future<LocationProblem?> ensurePermission() async {
    asked++;
    return problem;
  }

  @override
  Future<GeoPoint?> position() async => point;

  @override
  Future<void> openSettings() async => openedSettings = true;
}
