/// Convert [text] to title case.
String toTitleCase(String text) {
   if (text.trim().isEmpty) {
    return '';
  }
  return text
      .split(' ')
      .map(
        (word) =>
            word.isEmpty
                ? word
                : word[0].toUpperCase() + word.substring(1).toLowerCase(),
      )
      .join(' ');
}
