/// Variant options such as {"size": "1 kg", "flavor": "Creamy"}.
library;

/// Common option labels, in the order they're shown.
const suggestedOptionKeys = [
  'size',
  'color',
  'flavor',
  'scent',
  'style',
  'count',
];

/// "Pack Size " → "pack_size" (matches the database rule: a–z and _, up to 20).
String normalizeOptionKey(String label) => label
    .trim()
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z]+'), '_')
    .replaceAll(RegExp(r'^_+|_+$'), '');

bool isValidOptionKey(String key) =>
    RegExp(r'^[a-z][a-z_]{0,19}$').hasMatch(key);

/// "pack_size" → "Pack size".
String optionKeyLabel(String key) {
  final words = key.replaceAll('_', ' ');
  return words.isEmpty ? words : words[0].toUpperCase() + words.substring(1);
}

/// Entries in display order: suggested keys first, then the rest alphabetically.
List<MapEntry<String, String>> orderedOptions(Map<String, String> options) {
  int rank(String key) {
    final i = suggestedOptionKeys.indexOf(key);
    return i == -1 ? suggestedOptionKeys.length : i;
  }

  final entries =
      options.entries.toList()..sort((a, b) {
        final byRank = rank(a.key).compareTo(rank(b.key));
        return byRank != 0 ? byRank : a.key.compareTo(b.key);
      });
  return entries;
}

/// "1 kg · Creamy", or "Standard" when there are no options.
String optionsLabel(Map<String, String> options) {
  if (options.isEmpty) return 'Standard';
  return orderedOptions(options).map((e) => e.value).join(' · ');
}

Map<String, String> parseOptions(Object? value) {
  if (value is! Map) return const {};
  return {
    for (final e in value.entries)
      if (e.value is String) e.key.toString(): e.value as String,
  };
}

bool sameOptions(Map<String, String> a, Map<String, String> b) =>
    a.length == b.length && a.entries.every((e) => b[e.key] == e.value);

/// Suggested product categories; people can type their own.
const suggestedCategories = [
  'Baby',
  'Bakery',
  'Books',
  'Clothing',
  'Dairy & eggs',
  'Deli',
  'Drinks',
  'Electronics',
  'Frozen',
  'Furniture',
  'Grocery',
  'Hardware',
  'Health & beauty',
  'Home',
  'Household',
  'Meat & seafood',
  'Pets',
  'Produce',
  'Seasonal',
  'Snacks',
  'Toys',
];
