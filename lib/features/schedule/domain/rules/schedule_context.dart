import 'package:meta/meta.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/locations/domain/entities/closure.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';
import 'package:shift_planner/features/locations/domain/entities/opening_hours.dart';
import 'package:shift_planner/features/schedule/domain/entities/absence.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';

@immutable
final class ScheduleContext {
  const new({
    this.shifts = const [],
    this.people = const {},
    this.locations = const {},
    this.openingHours = const [],
    this.closures = const [],
    this.absences = const [],
    this.weekStart,
  });

  final List<Shift> shifts;

  /// By id, so a rule can look up `people[shift.personId]` directly.
  final Map<String, Person> people;
  final Map<String, Location> locations;
  final List<OpeningHours> openingHours;
  final List<Closure> closures;
  final List<Absence> absences;

  /// Monday (midnight) of the week being judged.
  ///
  /// Needed by week rules that look at every day, such as seller coverage.
  /// `null` when only single shifts are checked.
  final DateTime? weekStart;

  /// The shifts of [shift]'s person, without [shift] itself.
  ///
  /// When an existing shift is edited, it must not clash with its old self.
  Iterable<Shift> shiftsOfSamePerson(Shift shift) => shifts.where(
    (existingShift) =>
        existingShift.personId == shift.personId &&
        existingShift.id != shift.id,
  );

  /// The shifts that start in the week of [weekStart], or all [shifts] when
  /// there is no [weekStart].
  ///
  /// [shifts] may also hold the days around the week, so rest time can be
  /// checked across Sunday night and Monday morning. Those shifts are only
  /// context: they are judged with their own week.
  Iterable<Shift> get shiftsInWeek {
    final start = weekStart;
    if (start == null) return shifts;
    final end = DateTime(start.year, start.month, start.day + 7);
    return shifts.where(
      (shift) => !shift.start.isBefore(start) && shift.start.isBefore(end),
    );
  }

  /// This context with [shift] in it: replacing the shift with the same id,
  /// or added when it is new, and without the shifts in [replacing]. Lets
  /// the rules judge a shift before it is saved.
  ScheduleContext withShift(
    Shift shift, {
    Iterable<String> replacing = const [],
  }) => ScheduleContext(
    shifts: [
      for (final existingShift in shifts)
        if (existingShift.id != shift.id &&
            !replacing.contains(existingShift.id))
          existingShift,
      shift,
    ],
    people: people,
    locations: locations,
    openingHours: openingHours,
    closures: closures,
    absences: absences,
    weekStart: weekStart,
  );

  /// Whether [location] is open on [day]: it has opening hours that
  /// weekday, and no closure that date.
  bool isOpen(Location location, DateTime day) {
    final hasHours = openingHours.any(
      (hours) =>
          hours.locationId == location.id && hours.weekday == day.weekday,
    );
    return hasHours && closureOn(location.id, day) == null;
  }

  /// The closure of the location with [locationId] on [day], if it has one.
  Closure? closureOn(String locationId, DateTime day) => closures
      .where(
        (closure) =>
            closure.locationId == locationId &&
            closure.date.year == day.year &&
            closure.date.month == day.month &&
            closure.date.day == day.day,
      )
      .firstOrNull;

  /// Whether the location with [locationId] has opening hours at all.
  /// Without any, when it is open is not known.
  bool hasOpeningHours(String locationId) =>
      openingHours.any((hours) => hours.locationId == locationId);
}
