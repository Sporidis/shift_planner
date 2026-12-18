/// The Monday of [date]'s week, at midnight.
///
/// Uses calendar days, not `Duration(days: n)`: a day is 23 or 25 hours in
/// the weeks the clocks change.
DateTime mondayOf(DateTime date) => DateTime(
  date.year,
  date.month,
  date.day - (date.weekday - DateTime.monday),
);
