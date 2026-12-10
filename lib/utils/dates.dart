/// YYYY-MM-DD in local time.
String formatDate(DateTime date) =>
    date.toLocal().toIso8601String().split('T').first;

/// "just now", "5 min ago", "3 h ago", "2 days ago", "3 weeks ago", else the
/// date (from 60 days).
String timeAgo(DateTime date, {DateTime? now}) {
  final diff = (now ?? DateTime.now()).difference(date);
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inHours < 1) return '${diff.inMinutes} min ago';
  if (diff.inDays < 1) return '${diff.inHours} h ago';
  if (diff.inDays < 14) {
    return diff.inDays == 1 ? '1 day ago' : '${diff.inDays} days ago';
  }
  if (diff.inDays < 60) return '${diff.inDays ~/ 7} weeks ago';
  return formatDate(date);
}
