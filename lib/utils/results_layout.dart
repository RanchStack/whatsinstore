import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// How search results are shown.
enum ResultsLayout { list, grid, map }

/// The layout this person last picked, remembered on the device.
final resultsLayout = ResultsLayoutChoice();

class ResultsLayoutChoice extends ValueNotifier<ResultsLayout> {
  static const _key = 'results_layout';

  ResultsLayoutChoice() : super(ResultsLayout.list);

  /// Reads the saved choice; stays on the list if there isn't one.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      value =
          ResultsLayout.values.asNameMap()[prefs.getString(_key)] ??
          ResultsLayout.list;
    } catch (_) {}
  }

  Future<void> choose(ResultsLayout layout) async {
    value = layout;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, layout.name);
    } catch (_) {}
  }
}
