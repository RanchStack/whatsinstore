/// Trim and collapse runs of whitespace ("  Big   Box " → "Big Box").
String cleanText(String? text) =>
    (text ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');

/// Cleaned text, or null when it's blank.
String? nullIfEmpty(String? text) {
  final cleaned = cleanText(text);
  return cleaned.isEmpty ? null : cleaned;
}

/// Escape the LIKE wildcards so user input matches literally.
String escapeLike(String text) =>
    text.replaceAllMapped(RegExp(r'[\\%_]'), (m) => '\\${m[0]}');

/// Double-quote a value for a PostgREST `or=(...)` filter so commas and
/// parentheses in user input can't break it.
String quoteFilter(String value) =>
    '"${value.replaceAll(r'\', r'\\').replaceAll('"', r'\"')}"';
