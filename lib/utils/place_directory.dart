import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:whats_in_store_app/models/city.dart';
import 'package:whats_in_store_app/utils/geo.dart';

/// Canada's cities, towns and villages, bundled with the app so suggestions
/// appear instantly as people type, offline, without sending what they type
/// anywhere. From GeoNames (CC BY 4.0); see assets/data/README.md.
class PlaceDirectory {
  static const asset = 'assets/data/ca_places.json';

  final List<City> places;
  final List<String> _keys;

  PlaceDirectory(this.places)
    : _keys = [for (final p in places) normalize(p.name)];

  static Future<PlaceDirectory>? _loading;

  /// Loads the bundled list once.
  static Future<PlaceDirectory> load({AssetBundle? bundle}) =>
      _loading ??= () async {
        final json = await (bundle ?? rootBundle).loadString(asset);
        final rows = jsonDecode(json) as List;
        return PlaceDirectory([
          for (final row in rows.cast<List>())
            City(
              name: row[0] as String,
              province: row[1] as String,
              centre: GeoPoint(
                (row[2] as num).toDouble(),
                (row[3] as num).toDouble(),
              ),
            ),
        ]);
      }();

  /// Lowercase, without accents or punctuation, "saint" as "st":
  /// "Saint-Jérôme" and "st jerome" match.
  static String normalize(String text) {
    const accents = {
      'à': 'a',
      'â': 'a',
      'ä': 'a',
      'á': 'a',
      'ç': 'c',
      'é': 'e',
      'è': 'e',
      'ê': 'e',
      'ë': 'e',
      'î': 'i',
      'ï': 'i',
      'í': 'i',
      'ô': 'o',
      'ö': 'o',
      'ó': 'o',
      'ù': 'u',
      'û': 'u',
      'ü': 'u',
      'ú': 'u',
      'ÿ': 'y',
      'ñ': 'n',
    };
    final lower =
        text.toLowerCase().split('').map((c) => accents[c] ?? c).join();
    return lower
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .replaceAll(RegExp(r'\bsaint\b'), 'st')
        .replaceAll(RegExp(r'\bsainte\b'), 'ste')
        .trim();
  }

  /// Places whose name starts with [query] (or has a word that does),
  /// biggest first; the list is already sorted by population.
  List<City> search(String query, {int limit = 8}) {
    final q = normalize(query);
    if (q.isEmpty) return const [];
    final starts = <City>[], words = <City>[];
    for (var i = 0; i < places.length; i++) {
      final key = _keys[i];
      if (key.startsWith(q)) {
        starts.add(places[i]);
      } else if (key.contains(' $q')) {
        words.add(places[i]);
      }
      if (starts.length >= limit) break;
    }
    return [...starts, ...words].take(limit).toList();
  }
}
