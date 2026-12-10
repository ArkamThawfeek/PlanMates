import 'package:intl/intl.dart';

/// Date and number formatting helpers.
class Fmt {
  Fmt._();

  static String dayTime(DateTime d) =>
      '${DateFormat('EEEE').format(d)} · ${DateFormat('h:mm a').format(d)}';

  static String shortDate(DateTime d) => DateFormat('MMM dd').format(d);

  static String fullDate(DateTime d) => DateFormat('EEEE, d MMMM').format(d);

  static String dateWithYear(DateTime d) => DateFormat('d MMM yyyy').format(d);

  /// "15 December 2026" (used in the voting results message).
  static String longDate(DateTime d) => DateFormat('d MMMM yyyy').format(d);

  static String time(DateTime d) => DateFormat('h:mm a').format(d);

  static String chipDate(DateTime d) =>
      '${DateFormat('EEEE').format(d).toUpperCase()} · ${DateFormat('h:mm a').format(d)}';

  static String money(double v) => v == 0
      ? 'Free'
      : NumberFormat.currency(symbol: 'Rs ', decimalDigits: 0).format(v);

  static String twoDigits(int n) => n.toString().padLeft(2, '0');

  /// "In 2 days", "Today", "Tomorrow", "3 days ago".
  static String relativeDay(DateTime d, DateTime now) {
    final a = DateTime(now.year, now.month, now.day);
    final b = DateTime(d.year, d.month, d.day);
    final diff = b.difference(a).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
    if (diff == -1) return 'Yesterday';
    if (diff > 1) return 'In $diff days';
    return '${-diff} days ago';
  }

  /// "12 min ago", "3 h ago", "2 d ago".
  static String ago(DateTime d, DateTime now) {
    final diff = now.difference(d);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} h ago';
    if (diff.inDays < 7) return '${diff.inDays} d ago';
    return shortDate(d);
  }

  /// "1d 08h", "3h 20m", "12m".
  static String countdown(Duration d) {
    if (d.isNegative) return '0m';
    if (d.inDays > 0) return '${d.inDays}d ${twoDigits(d.inHours % 24)}h';
    if (d.inHours > 0) return '${d.inHours}h ${twoDigits(d.inMinutes % 60)}m';
    return '${d.inMinutes}m';
  }

  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return '?';
    return parts.first[0].toUpperCase();
  }

  static String firstName(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    return parts.isEmpty || parts.first.isEmpty ? 'there' : parts.first;
  }
}
