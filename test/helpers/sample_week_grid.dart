// A small, hand-made week for the schedule's widget tests.
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';
import 'package:shift_planner/features/schedule/domain/entities/absence.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';
import 'package:shift_planner/features/schedule/presentation/week_grid.dart';

/// Monday 14 December 2026: the week of [sampleWeekGrid].
final sampleMonday = DateTime(2026, 12, 14);

/// [hour] o'clock, [day] days after [sampleMonday].
DateTime _at(int day, int hour) => DateTime(
  sampleMonday.year,
  sampleMonday.month,
  sampleMonday.day + day,
  hour,
);

Person _person(
  String id,
  String firstName,
  JobFunction job,
  String home, {
  bool isStudent = false,
}) => Person(
  id: id,
  firstName: firstName,
  lastName: 'Peeters',
  jobFunction: job,
  contractHours: 38,
  homeLocationId: home,
  isStudent: isStudent,
);

/// A small week: Tom leads Gent, Lien is a student who breaks a rule on
/// Wednesday, Pieter bakes on Monday, and Tom has an exam on Thursday.
WeekGrid sampleWeekGrid() {
  final context = sampleContext();
  return buildWeekGrid(context, const [
    RuleViolation(
      rule: RuleId.studentWeekday,
      severity: Severity.warn,
      shiftId: 's-lien',
      personId: 'lien',
    ),
  ]);
}

/// The same people and locations, without a single shift.
WeekGrid emptyWeekGrid() => buildWeekGrid(
  ScheduleContext(
    weekStart: sampleMonday,
    locations: sampleContext().locations,
    people: sampleContext().people,
  ),
  const [],
);

/// The data behind [sampleWeekGrid].
ScheduleContext sampleContext() {
  return ScheduleContext(
    weekStart: sampleMonday,
    locations: const {
      'gent': Location(
        id: 'gent',
        name: 'Gent',
        type: LocationType.shop,
        color: LocationColor.blue,
        personInChargeId: 'tom',
      ),
      'bakehouse': Location(
        id: 'bakehouse',
        name: 'Bakehouse',
        type: LocationType.bakehouse,
        color: LocationColor.amber,
      ),
    },
    people: {
      'tom': _person('tom', 'Tom', JobFunction.seller, 'gent'),
      'lien': _person(
        'lien',
        'Lien',
        JobFunction.seller,
        'gent',
        isStudent: true,
      ),
      'pieter': _person('pieter', 'Pieter', JobFunction.baker, 'bakehouse'),
    },
    shifts: [
      Shift(
        id: 's-tom',
        personId: 'tom',
        locationId: 'gent',
        start: _at(1, 7),
        end: _at(1, 15),
      ),
      Shift(
        id: 's-lien',
        personId: 'lien',
        locationId: 'gent',
        start: _at(2, 14),
        end: _at(2, 18),
      ),
      Shift(
        id: 's-pieter',
        personId: 'pieter',
        locationId: 'bakehouse',
        start: _at(0, 3),
        end: _at(0, 11),
      ),
    ],
    absences: [
      Absence(
        id: 'a-tom',
        personId: 'tom',
        start: _at(3, 0),
        end: _at(4, 0),
        type: AbsenceType.exam,
      ),
    ],
  );
}
