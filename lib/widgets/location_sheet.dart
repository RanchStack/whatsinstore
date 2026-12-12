import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/controllers/store_controller.dart';
import 'package:whats_in_store_app/models/city.dart';
import 'package:whats_in_store_app/providers/location_provider.dart';
import 'package:whats_in_store_app/theme.dart';
import 'package:whats_in_store_app/utils/geo.dart';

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
  /// Given in tests; otherwise loaded from the stores.
  final List<City>? cities;

  const LocationSheet({this.cities, super.key});

  @override
  State<LocationSheet> createState() => _LocationSheetState();
}

class _LocationSheetState extends State<LocationSheet> {
  late Future<List<City>> _cities = _loadCities();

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
            Text('Or choose a city', style: text.titleSmall),
            const SizedBox(height: 6),
            FutureBuilder(
              future: _cities,
              builder: (context, snap) {
                if (snap.hasError) {
                  return Row(
                    children: [
                      const Expanded(child: Text("Couldn't load cities.")),
                      TextButton(
                        onPressed:
                            () => setState(() => _cities = _loadCities()),
                        child: const Text('Try again'),
                      ),
                    ],
                  );
                }
                final cities = snap.data;
                if (cities == null) {
                  return const Padding(
                    padding: EdgeInsets.all(12),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                return Column(
                  children: [
                    for (final city in cities)
                      _Choice(
                        icon: Icons.location_city_outlined,
                        title: city.name,
                        subtitle:
                            '${city.storeCount} ${city.storeCount == 1 ? 'store' : 'stores'}',
                        selected:
                            location.mode == LocationMode.city &&
                            location.cityName == city.name,
                        // Stays open so they can pick how far around it.
                        onTap: () => location.useCity(city),
                      ),
                    if (location.mode == LocationMode.city) _HowFar(location),
                  ],
                );
              },
            ),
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

class _Choice extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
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
    subtitle: Text(subtitle),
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
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final km in LocationProvider.radiusChoices)
                ChoiceChip(
                  label: Text(formatDistance(km)),
                  selected: location.radiusKm == km,
                  onSelected: (_) => location.setRadius(km),
                ),
            ],
          ),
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
