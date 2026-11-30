import 'package:intl/intl.dart';

/// Small, pure date helpers used by the business logic and the UI.
abstract final class AppDates {
  static DateTime monthStart(DateTime d) => DateTime(d.year, d.month);

  static DateTime addMonths(DateTime month, int delta) => DateTime(month.year, month.month + delta);

  static DateTime dayStart(DateTime d) => DateTime(d.year, d.month, d.day);

  static bool isSameMonth(DateTime a, DateTime b) => a.year == b.year && a.month == b.month;

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static int daysInMonth(DateTime d) => DateTime(d.year, d.month + 1, 0).day;

  /// Whole calendar months from [from] to [to]: Jan 31 → Feb 1 is 1 month.
  static int monthsBetween(DateTime from, DateTime to) =>
      (to.year - from.year) * 12 + (to.month - from.month);

  /// "Today", "Yesterday" or e.g. "Mon, 24 Nov".
  static String relativeDay(DateTime date, DateTime now) {
    final diff = dayStart(now).difference(dayStart(date)).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    final sameYear = date.year == now.year;
    return DateFormat(sameYear ? 'EEE, d MMM' : 'EEE, d MMM y').format(date);
  }

  static String monthLabel(DateTime d) => DateFormat('MMMM y').format(d);
  static String shortMonth(DateTime d) => DateFormat('MMM').format(d);
  static String fullDate(DateTime d) => DateFormat('d MMM y').format(d);
}
