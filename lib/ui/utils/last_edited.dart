/// Short, friendly description of when something was last edited, e.g.
/// "Just now", "5 min ago", "3 h ago", "Yesterday", "4 days ago", or
/// "Mar 7, 2026" for anything older than a week.
///
/// [now] is only passed by tests.
String formatLastEdited(DateTime when, {DateTime? now}) {
  final current = now ?? DateTime.now();
  final ago = current.difference(when);
  if (ago.inMinutes < 1) return 'Just now';
  if (ago.inHours < 1) return '${ago.inMinutes} min ago';
  if (ago.inDays < 1) return '${ago.inHours} h ago';
  if (ago.inDays == 1) return 'Yesterday';
  if (ago.inDays < 7) return '${ago.inDays} days ago';
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final local = when.toLocal();
  return '${months[local.month - 1]} ${local.day}, ${local.year}';
}
