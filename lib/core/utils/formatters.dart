import 'package:intl/intl.dart';

final _weekday = DateFormat('EEE, d MMM');
final _time = DateFormat('h:mm a');
final _monthShort = DateFormat('MMM');
final _dayNum = DateFormat('d');
final _fullDate = DateFormat('EEEE, d MMMM yyyy');

String formatDay(DateTime d) => _weekday.format(d);
String formatTime(DateTime d) => _time.format(d);
String formatWhen(DateTime d) => '${_weekday.format(d)} · ${_time.format(d)}';
String formatMonth(DateTime d) => _monthShort.format(d).toUpperCase();
String formatDayNumber(DateTime d) => _dayNum.format(d);
String formatFullDate(DateTime d) => _fullDate.format(d);

String greeting() {
  final h = DateTime.now().hour;
  if (h < 12) return 'Good morning';
  if (h < 17) return 'Good afternoon';
  return 'Good evening';
}

String initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  return parts.take(2).map((p) => p[0].toUpperCase()).join();
}

String timeAgo(DateTime t) {
  final diff = DateTime.now().difference(t);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inHours < 1) return '${diff.inMinutes}m ago';
  if (diff.inDays < 1) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return formatDay(t);
}
