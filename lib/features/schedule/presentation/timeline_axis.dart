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

  /// Where a shift from [from] to [to] sits on the axis of [day] (midnight),
  /// kept between 0 and 1: before 03:00 starts at the left edge, past 22:00
  /// ends at the right one.
  static ({double start, double end}) spanOf(
    DateTime day,
    DateTime from,
    DateTime to,
  ) {
    double at(DateTime time) => fraction(time.difference(day)).clamp(0.0, 1.0);
    return (start: at(from), end: at(to));
  }
}
