/// Mirrors the `public.stock_level` enum in Postgres.
enum StockLevel {
  none('None'),
  few('Few'),
  some('Some'),
  lots('Lots');

  const StockLevel(this.label);

  final String label;

  static StockLevel? fromDb(String? value) {
    if (value == null) return null;
    for (final level in StockLevel.values) {
      if (level.name == value) return level;
    }
    return null;
  }
}
