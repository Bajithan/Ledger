import 'package:intl/intl.dart';

/// Pure-Dart date helpers for day-precision dates and consistent display.
abstract final class AppDateUtils {
  static final DateFormat _shortDate = DateFormat('MMM d', 'en_US');
  static final DateFormat _mediumDate = DateFormat('MMM d, y', 'en_US');
  static final DateFormat _monthTitle = DateFormat('MMMM y', 'en_US');
  static final DateFormat _monthShort = DateFormat('MMM y', 'en_US');
  static final DateFormat _isoDate = DateFormat('yyyy-MM-dd', 'en_US');

  /// Strips time components to local midnight.
  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Encodes a calendar day as an integer YYYYMMDD (timezone-proof).
  static int toYyyymmdd(DateTime d) => d.year * 10000 + d.month * 100 + d.day;

  /// Decodes an integer YYYYMMDD back into a local DateTime at midnight.
  static DateTime fromYyyymmdd(int value) {
    final year = value ~/ 10000;
    final month = (value % 10000) ~/ 100;
    final day = value % 100;
    return DateTime(year, month, day);
  }

  /// "Dec 6"
  static String formatShortDate(DateTime d) => _shortDate.format(d);

  /// "Dec 6, 2026"
  static String formatMediumDate(DateTime d) => _mediumDate.format(d);

  /// "December 2026"
  static String formatMonthTitle(DateTime d) => _monthTitle.format(d);

  /// "Dec 2026"
  static String formatMonthShort(DateTime d) => _monthShort.format(d);

  /// "2026-12-06"
  static String formatIsoDate(DateTime d) => _isoDate.format(d);

  /// First day of [month] (year, month, 1).
  static DateTime monthStart(DateTime month) =>
      DateTime(month.year, month.month, 1);

  /// Last day of [month] (year, month + 1, 0).
  static DateTime monthEnd(DateTime month) =>
      DateTime(month.year, month.month + 1, 0);

  /// True if [a] and [b] fall in the same calendar year and month.
  static bool isSameMonth(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month;

  /// Returns a month shifted by [delta] months.
  static DateTime addMonths(DateTime month, int delta) =>
      DateTime(month.year, month.month + delta, 1);
}
