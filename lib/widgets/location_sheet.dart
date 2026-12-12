import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/controllers/store_controller.dart';
import 'package:whats_in_store_app/models/city.dart';
import 'package:whats_in_store_app/providers/location_provider.dart';
import 'package:whats_in_store_app/theme.dart';
import 'package:whats_in_store_app/utils/geo.dart';
import 'package:whats_in_store_app/utils/place_directory.dart';

/// Lets the person choose where to search: their location (and how far), a
/// city, or anywhere.
Future<void> showLocationSheet(BuildContext context, {List<City>? cities}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.canvas,
      builder: (_) => LocationSheet(cities: cities),
    );

/// The chip that shows the current choice and opens [showLocationSheet].
class LocationChip extends StatelessWidget {
  const LocationChip({super.key});

  @override
  Widget build(BuildContext context) {
    final location = context.watch<LocationProvider>();
    final on = location.mode != LocationMode.anywhere;
    return ActionChip(
      avatar: Icon(
        on ? Icons.location_on : Icons.location_off_outlined,
        color: on ? AppColors.primary : AppColors.ink,
      ),
      label: Text(location.label),
      backgroundColor: on ? AppColors.primaryWash : null,
      onPressed: () => showLocationSheet(context),
    );
  }
}

class LocationSheet extends StatefulWidget {
  /// Cities with stores, as quick picks; given in tests, otherwise loaded.
  final List<City>? cities;

  /// Every place to search; given in tests, otherwise the bundled list.
  final PlaceDirectory? directory;

  const LocationSheet({this.cities, this.directory, super.key});

  @override
  State<LocationSheet> createState() => _LocationSheetState();
}

class _LocationSheetState extends State<LocationSheet> {
  late final Future<List<City>> _cities = _loadCities();
  late final Future<PlaceDirectory> _directory =
      widget.directory != null
          ? Future.value(widget.directory)
          : PlaceDirectory.load();
  final _cityQuery = TextEditingController();

  @override
  void dispose() {
    _cityQuery.dispose();
    super.dispose();
  }

  void _clearQuery() => setState(_cityQuery.clear);

  Future<List<City>> _loadCities() =>
      widget.cities != null
          ? Future.value(widget.cities)
          : StoreController.instance.cities();

  Future<void> _useDevice() async {
    final location = context.read<LocationProvider>();
    // Stays open so they can pick how far to search.
    await location.useDevice();
  }

  void _choose(Future<void> Function() choice) {
    choice();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final location = context.watch<LocationProvider>();
    final text = Theme.of(context).textTheme;
    final device = location.mode == LocationMode.device;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Search near', style: text.titleLarge),
            const SizedBox(height: 4),
            Text(
              'See stores, finds and stock check requests close to you.',
              style: text.bodyMedium?.copyWith(color: AppColors.muted),
            ),
            const SizedBox(height: 16),
            _Choice(
              icon: Icons.my_location,
              title: 'My current location',
              subtitle:
                  location.locating
                      ? 'Finding you...'
                      : "Uses your phone's location while you use the app",
              selected: device && location.point != null,
              onTap: location.locating ? null : _useDevice,
            ),
            if (location.problem case final problem?)
              _Problem(problem, onOpenSettings: location.openSettings),
            if (device && location.point != null) _HowFar(location),
            const SizedBox(height: 20),
            Text('Or choose a city or town', style: text.titleSmall),
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey('city_search'),
              controller: _cityQuery,
              textInputAction: TextInputAction.search,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Start typing a city or town',
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                suffixIcon:
                    _cityQuery.text.isEmpty
                        ? null
                        : IconButton(
                          tooltip: 'Clear',
                          icon: const Icon(Icons.close, size: 20),
                          onPressed: _clearQuery,
                        ),
              ),
            ),
            const SizedBox(height: 6),
            if (_cityQuery.text.trim().isEmpty)
              _storeCities(location)
            else
              _matches(location),
            if (location.mode == LocationMode.city) _HowFar(location),
            const SizedBox(height: 8),
            _Choice(
              icon: Icons.public,
              title: 'Anywhere',
              subtitle: "Don't filter by location",
              selected: location.mode == LocationMode.anywhere,
              onTap: () => _choose(location.useAnywhere),
            ),
          ],
        ),
      ),
    );
  }
}

extension on _LocationSheetState {
  bool _isChosen(LocationProvider location, City city) =>
      location.mode == LocationMode.city &&
      location.cityName == city.name &&
      (location.point == null || location.point!.kmTo(city.centre) < 5);

  /// Before typing: the cities the app has stores in.
  Widget _storeCities(LocationProvider location) => FutureBuilder(
    future: _cities,
    builder: (context, snap) {
      final cities = snap.data;
      if (cities == null || cities.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 6, 4, 2),
            child: Text(
              'CITIES WITH STORES',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppColors.muted,
                letterSpacing: 0.8,
              ),
            ),
          ),
          for (final city in cities)
            _Choice(
              icon: Icons.location_city_outlined,
              title: city.label,
              subtitle:
                  '${city.storeCount} ${city.storeCount == 1 ? 'store' : 'stores'}',
              selected: _isChosen(location, city),
              // Stays open so they can pick how far around it.
              onTap: () => location.useCity(city),
            ),
        ],
      );
    },
  );

  /// While typing: matching places, as they type.
  Widget _matches(LocationProvider location) => FutureBuilder(
    future: _directory,
    builder: (context, snap) {
      final directory = snap.data;
      if (snap.hasError) {
        return const Padding(
          padding: EdgeInsets.all(8),
          child: Text("Couldn't load the list of places."),
        );
      }
      if (directory == null) return const LinearProgressIndicator();
      final matches = directory.search(_cityQuery.text);
      if (matches.isEmpty) {
        return Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            'No Canadian city or town matches "${_cityQuery.text.trim()}".',
            style: const TextStyle(color: AppColors.muted),
          ),
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final city in matches)
            _Choice(
              icon: Icons.place_outlined,
              title: city.label,
              subtitle: null,
              selected: _isChosen(location, city),
              onTap: () {
                FocusScope.of(context).unfocus();
                _clearQuery();
                location.useCity(city);
              },
            ),
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 4, 4, 0),
            child: Text(
              'Places from GeoNames (CC BY 4.0)',
              style: TextStyle(fontSize: 11, color: AppColors.muted),
            ),
          ),
        ],
      );
    },
  );
}

class _Choice extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback? onTap;

  const _Choice({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    tileColor: selected ? AppColors.primaryWash : null,
    leading: Icon(icon, color: AppColors.primary),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
    subtitle: subtitle == null ? null : Text(subtitle!),
    trailing:
        selected ? const Icon(Icons.check, color: AppColors.primary) : null,
    onTap: onTap,
  );
}

class _Problem extends StatelessWidget {
  final LocationProblem problem;
  final VoidCallback onOpenSettings;

  const _Problem(this.problem, {required this.onOpenSettings});

  @override
  Widget build(BuildContext context) {
    final (message, settings) = switch (problem) {
      LocationProblem.servicesOff => (
        'Location is turned off on this phone. Turn it on, or choose a city.',
        false,
      ),
      LocationProblem.denied => (
        'whatsinstore needs permission to use your location. You can choose a city instead.',
        false,
      ),
      LocationProblem.deniedForever => (
        'Location is off for whatsinstore. Turn it on in Settings, or choose a city.',
        true,
      ),
      LocationProblem.failed => (
        "Couldn't find your location just now. Try again, or choose a city.",
        false,
      ),
    };
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.roseWash,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message, style: const TextStyle(color: AppColors.roseInk)),
          if (settings)
            TextButton(
              onPressed: onOpenSettings,
              child: const Text('Open Settings'),
            ),
        ],
      ),
    );
  }
}

/// How far to search, from the phone or the city, and Done.
class _HowFar extends StatelessWidget {
  final LocationProvider location;

  const _HowFar(this.location);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final from =
        location.mode == LocationMode.city
            ? 'from ${location.cityName}'
            : 'from you';
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('How far $from', style: text.titleSmall),
          const SizedBox(height: 2),
          DistanceSlider(location),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }
}

/// How far to search, as a slider that snaps to [LocationProvider.radiusStops].
/// Searches again only when the person lets go.
class DistanceSlider extends StatefulWidget {
  final LocationProvider location;

  const DistanceSlider(this.location, {super.key});

  @override
  State<DistanceSlider> createState() => _DistanceSliderState();
}

class _DistanceSliderState extends State<DistanceSlider> {
  static const _stops = LocationProvider.radiusStops;

  /// The stop being dragged to; null when not dragging.
  int? _dragging;

  /// The stop nearest the saved distance.
  int get _saved {
    final km = widget.location.radiusKm;
    var best = 0;
    for (var i = 1; i < _stops.length; i++) {
      if ((_stops[i] - km).abs() < (_stops[best] - km).abs()) best = i;
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    final index = _dragging ?? _saved;
    final label = 'Within ${formatDistance(_stops[index])}';
    const ends = TextStyle(fontSize: 12, color: AppColors.muted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.primary,
          ),
        ),
        Slider(
          value: index.toDouble(),
          max: (_stops.length - 1).toDouble(),
          divisions: _stops.length - 1,
          label: label,
          semanticFormatterCallback:
              (v) => 'Within ${formatDistance(_stops[v.round()])}',
          onChanged: (v) => setState(() => _dragging = v.round()),
          onChangeEnd: (v) {
            widget.location.setRadius(_stops[v.round()]);
            setState(() => _dragging = null);
          },
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(formatDistance(_stops.first), style: ends),
              Text(formatDistance(_stops.last), style: ends),
            ],
          ),
        ),
      ],
    );
  }
}
