import 'package:intl/intl.dart';

/// The Monday of [date]'s week, at midnight.
///
/// Uses calendar days, not `Duration(days: n)`: a day is 23 or 25 hours in
/// the weeks the clocks change.
DateTime mondayOf(DateTime date) => DateTime(
  date.year,
  date.month,
  date.day - (date.weekday - DateTime.monday),
);

/// The ISO 8601 week number of [date]: weeks start on Monday, and week 1
/// is the week that holds the year's first Thursday.
int isoWeekOf(DateTime date) {
  // UTC, so a clock change cannot make a day 23 hours long.
  final thursday = DateTime.utc(
    date.year,
    date.month,
    date.day - date.weekday + DateTime.thursday,
  );
  final dayOfYear = thursday.difference(DateTime.utc(thursday.year)).inDays;
  return dayOfYear ~/ 7 + 1;
}

/// The days of the week starting at [monday], e.g. "14–20 December 2026".
///
/// Across months: "30 November – 6 December 2026"; across years:
/// "28 December 2026 – 3 January 2027".
String weekRangeLabel(DateTime monday) {
  final sunday = DateTime(monday.year, monday.month, monday.day + 6);
  final full = DateFormat('d MMMM y');

  if (monday.year != sunday.year) {
    return '${full.format(monday)} - ${full.format(sunday)}';
  }
  if (monday.month != sunday.month) {
    return '${DateFormat('d MMMM').format(monday)} - ${full.format(sunday)}';
  }
  return '${monday.day}-${full.format(sunday)}';
}

/// "07:00": hours and minutes, always two digits.
String clockTime(DateTime time) =>
    '${_twoDigits(time.hour)}:${_twoDigits(time.minute)}';

/// "07" for a whole hour, "07:30" otherwise. For tight spots like a shift bar.
String shortClockTime(DateTime time) =>
    time.minute == 0 ? _twoDigits(time.hour) : clockTime(time);

/// "07:30" for a time of day given as time since midnight.
String clockTimeOf(Duration timeOfDay) =>
    '${_twoDigits(timeOfDay.inHours)}:'
    '${_twoDigits(timeOfDay.inMinutes.remainder(60))}';

String _twoDigits(int n) => n.toString().padLeft(2, '0');
