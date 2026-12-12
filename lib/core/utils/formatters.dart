import 'package:intl/intl.dart';

final _day = DateFormat('EEE, d MMM');
final _time = DateFormat('h:mm a');

String formatDay(DateTime d) => _day.format(d);

String formatTime(DateTime d) => _time.format(d);

String formatWhen(DateTime d) => '${_day.format(d)} · ${_time.format(d)}';

String initialsOf(String name) {
  final parts =
      name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  return parts.take(2).map((p) => p[0].toUpperCase()).join();
}

String timeAgo(DateTime t) {
  final diff = DateTime.now().difference(t);
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inHours < 1) return '${diff.inMinutes}m ago';
  if (diff.inDays < 1) return '${diff.inHours}h ago';
  return '${diff.inDays}d ago';
}
