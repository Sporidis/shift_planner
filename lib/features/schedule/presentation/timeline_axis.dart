/// The hours a day column shows: 03:00 to 22:00.
///
/// The day header's ticks and the day cell's shift bars both use it, so
/// they always line up.
abstract final class TimelineAxis {
  static const start = Duration(hours: 3);
  static const length = Duration(hours: 19);

  /// The hours that get a tick in the day header and a line in the cells.
  static const tickHours = [6, 12, 18];

  /// Where [timeOfDay] falls on the axis: 0 at 03:00, 1 at 22:00.
  static double fraction(Duration timeOfDay) =>
      (timeOfDay - start).inMinutes / length.inMinutes;
}
