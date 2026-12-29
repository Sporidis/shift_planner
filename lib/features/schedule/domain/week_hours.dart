import 'package:shift_planner/features/schedule/domain/entities/shift.dart';

/// The shifts of [shifts] that start in the week of [weekStart]: from that
/// Monday at midnight up to, not including, the next.
Iterable<Shift> shiftsStartingInWeek(
  Iterable<Shift> shifts,
  DateTime weekStart,
) {
  final weekEnd = DateTime(weekStart.year, weekStart.month, weekStart.day + 7);
  return shifts.where(
    (shift) =>
        !shift.start.isBefore(weekStart) && shift.start.isBefore(weekEnd),
  );
}

/// How many hours each person works in [shifts], by person id. Someone
/// without a shift in it is missing: they work none.
///
/// One pass over the shifts, whatever the number of people.
Map<String, double> hoursByPerson(Iterable<Shift> shifts) {
  final minutesByPerson = <String, int>{};
  for (final shift in shifts) {
    minutesByPerson.update(
      shift.personId,
      (minutes) => minutes + shift.duration.inMinutes,
      ifAbsent: () => shift.duration.inMinutes,
    );
  }
  return {
    for (final MapEntry(key: personId, value: minutes)
        in minutesByPerson.entries)
      personId: minutes / 60,
  };
}
