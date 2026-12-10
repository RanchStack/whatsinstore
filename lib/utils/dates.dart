/// YYYY-MM-DD in local time.
String formatDate(DateTime date) =>
    date.toLocal().toIso8601String().split('T').first;

/// "just now", "5 min ago", "3 h ago", "2 days ago", else the date.
String timeAgo(DateTime date, {DateTime? now}) {
  final diff = (now ?? DateTime.now()).difference(date);
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inHours < 1) return '${diff.inMinutes} min ago';
  if (diff.inDays < 1) return '${diff.inHours} h ago';
  if (diff.inDays < 7) {
    return diff.inDays == 1 ? '1 day ago' : '${diff.inDays} days ago';
  }
  return formatDate(date);
}
