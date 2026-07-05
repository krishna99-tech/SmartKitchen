import 'package:intl/intl.dart';

/// Format a Unix timestamp (seconds or ISO string) into a human-readable label.
String formatTimestamp(String? ts) {
  if (ts == null || ts.isEmpty) return 'Unknown';
  try {
    final n = num.tryParse(ts);
    DateTime dt;
    if (n != null) {
      // Unix epoch seconds vs milliseconds
      if (n > 9999999999) {
        dt = DateTime.fromMillisecondsSinceEpoch(n.toInt());
      } else {
        dt = DateTime.fromMillisecondsSinceEpoch((n * 1000).toInt());
      }
    } else {
      dt = DateTime.parse(ts).toLocal();
    }
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    
    final nowDay = DateTime(now.year, now.month, now.day);
    final dtDay = DateTime(dt.year, dt.month, dt.day);
    final dayDiff = nowDay.difference(dtDay).inDays;
    
    if (dayDiff == 0) {
      if (diff.inHours < 24) return '${diff.inHours}h ago';
      return DateFormat.jm().format(dt);
    } else if (dayDiff == 1) {
      return 'Yesterday at ${DateFormat.jm().format(dt)}';
    } else {
      return DateFormat('MMM d, h:mm a').format(dt);
    }
  } catch (_) {
    return ts;
  }
}

/// Format a DateTime into short date (e.g. "MMM d")
String shortDate(DateTime dt) => DateFormat('MMM d').format(dt);

/// Format a DateTime into short date with day name (e.g. "MMM d (EEEE)")
String shortDateWithDay(DateTime dt) {
  final now = DateTime.now();
  if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
    return 'Today (${DateFormat('EEEE').format(dt)})';
  }
  return '${DateFormat('MMM d').format(dt)} (${DateFormat('EEEE').format(dt)})';
}

/// Return "Today (DayName)"
String todayWithDay() {
  return 'Today (${DateFormat('EEEE').format(DateTime.now())})';
}

/// Return "Yesterday (DayName)"
String yesterdayWithDay() {
  final yesterday = DateTime.now().subtract(const Duration(days: 1));
  return 'Yesterday (${DateFormat('EEEE').format(yesterday)})';
}

/// Format weight value with unit
String formatWeight(double g, {bool compact = false, String unit = 'g'}) {
  if (compact && g >= 1000 && unit == 'g') return '${(g / 1000).toStringAsFixed(1)}kg';
  return '${g.toStringAsFixed(g >= 100 ? 0 : 1)}$unit';
}

/// Percentage string
String fmtPct(double v) => '${v.clamp(0, 100).toStringAsFixed(0)}%';

/// Days remaining label
String daysLabel(int days) {
  if (days >= 999) return 'N/A';
  if (days == 0) return 'Today';
  if (days == 1) return '1 day';
  return '$days days';
}

/// Hour label (12-hour format)
String hourLabel(int h) {
  if (h == 0) return '12 AM';
  if (h == 12) return '12 PM';
  return h < 12 ? '$h AM' : '${h - 12} PM';
}
