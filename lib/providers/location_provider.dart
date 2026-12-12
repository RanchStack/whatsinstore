import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:whats_in_store_app/models/city.dart';
import 'package:whats_in_store_app/utils/geo.dart';

/// Where the app searches around: the phone's location, a city the person
/// picked, or nowhere in particular.
enum LocationMode { anywhere, device, city }

/// Why the phone's location isn't available.
enum LocationProblem { servicesOff, denied, deniedForever, failed }

/// Reads the phone's position. Swapped out in tests.
abstract class Locator {
  Future<LocationProblem?> ensurePermission();
  Future<GeoPoint?> position();
  Future<void> openSettings();
}

class DeviceLocator implements Locator {
  const DeviceLocator();

  @override
  Future<LocationProblem?> ensurePermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationProblem.servicesOff;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return switch (permission) {
      LocationPermission.denied => LocationProblem.denied,
      LocationPermission.deniedForever => LocationProblem.deniedForever,
      _ => null,
    };
  }

  @override
  Future<GeoPoint?> position() async {
    try {
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );
      return GeoPoint(p.latitude, p.longitude);
    } catch (_) {
      final last = await Geolocator.getLastKnownPosition();
      return last == null ? null : GeoPoint(last.latitude, last.longitude);
    }
  }

  @override
  Future<void> openSettings() => Geolocator.openAppSettings();
}

class LocationProvider extends ChangeNotifier {
  /// The distance slider's stops: fine steps nearby, big ones further out.
  static const radiusStops = [
    1.0, 2.0, 5.0, 10.0, 15.0, 20.0, 25.0, 50.0, 75.0, 100.0, //
  ];

  /// A city starts out covering its suburbs too.
  static const defaultCityRadiusKm = 25.0;

  final Locator _locator;

  LocationProvider({Locator locator = const DeviceLocator()})
    : _locator = locator;

  LocationMode _mode = LocationMode.anywhere;
  GeoPoint? _point;
  String? _cityName;
  double _radiusKm = 10;
  double _cityRadiusKm = defaultCityRadiusKm;
  bool _locating = false;
  LocationProblem? _problem;

  LocationMode get mode => _mode;
  bool get locating => _locating;
  LocationProblem? get problem => _problem;
  String? get cityName => _cityName;
  double get radiusKm => _mode == LocationMode.city ? _cityRadiusKm : _radiusKm;

  /// The phone's position or the city's centre; null when searching anywhere.
  GeoPoint? get point => _mode == LocationMode.anywhere ? null : _point;

  /// What to search within; null means everywhere.
  Area? get area => point == null ? null : Area(point!, radiusKm);

  /// "Within 10 km", "Near Edmonton", "Anywhere".
  String get label => switch (_mode) {
    LocationMode.anywhere => 'Anywhere',
    LocationMode.device =>
      _point == null ? 'Finding you...' : 'Within ${formatDistance(_radiusKm)}',
    LocationMode.city =>
      '${_cityName ?? 'City'} · ${formatDistance(_cityRadiusKm)}',
  };

  static const _kMode = 'location_mode',
      _kCity = 'location_city',
      _kLat = 'location_city_lat',
      _kLng = 'location_city_lng',
      _kRadius = 'location_radius_km',
      _kCityRadius = 'location_city_radius_km';

  /// Restores the last choice. Doesn't ask for permission: if the phone's
  /// location was chosen before, permission was already given.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _radiusKm = prefs.getDouble(_kRadius) ?? _radiusKm;
      _cityRadiusKm = prefs.getDouble(_kCityRadius) ?? _cityRadiusKm;
      switch (prefs.getString(_kMode)) {
        case 'device':
          _mode = LocationMode.device;
          notifyListeners();
          await _locate(ask: false);
        case 'city':
          final lat = prefs.getDouble(_kLat), lng = prefs.getDouble(_kLng);
          if (lat != null && lng != null) {
            _mode = LocationMode.city;
            _cityName = prefs.getString(_kCity);
            _point = GeoPoint(lat, lng);
          }
      }
    } catch (_) {}
    notifyListeners();
  }

  /// Uses the phone's location, asking for permission if needed. Returns the
  /// problem when it can't.
  Future<LocationProblem?> useDevice() async {
    _mode = LocationMode.device;
    _point = null;
    notifyListeners();
    final problem = await _locate(ask: true);
    if (problem == null) await _save();
    return problem;
  }

  Future<LocationProblem?> _locate({required bool ask}) async {
    _locating = true;
    _problem = null;
    notifyListeners();
    try {
      final permission = await _locator.ensurePermission();
      final point = permission == null ? await _locator.position() : null;
      _problem = permission ?? (point == null ? LocationProblem.failed : null);
      if (_problem != null) {
        // Fall back to searching everywhere rather than showing nothing.
        _mode = LocationMode.anywhere;
      } else {
        _point = point;
      }
    } finally {
      _locating = false;
      notifyListeners();
    }
    return _problem;
  }

  Future<void> useCity(City city) async {
    _mode = LocationMode.city;
    _cityName = city.name;
    _point = city.centre;
    _problem = null;
    notifyListeners();
    await _save();
  }

  Future<void> useAnywhere() async {
    _mode = LocationMode.anywhere;
    _problem = null;
    notifyListeners();
    await _save();
  }

  /// How far to search from the phone or the city, whichever is in use.
  Future<void> setRadius(double km) async {
    if (_mode == LocationMode.city) {
      _cityRadiusKm = km;
    } else {
      _radiusKm = km;
    }
    notifyListeners();
    await _save();
  }

  Future<void> openSettings() => _locator.openSettings();

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kMode, _mode.name);
      await prefs.setDouble(_kRadius, _radiusKm);
      await prefs.setDouble(_kCityRadius, _cityRadiusKm);
      if (_mode == LocationMode.city && _point != null) {
        await prefs.setString(_kCity, _cityName ?? '');
        await prefs.setDouble(_kLat, _point!.lat);
        await prefs.setDouble(_kLng, _point!.lng);
      }
    } catch (_) {}
  }
}
