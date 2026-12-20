import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';
import 'package:shift_planner/features/locations/domain/entities/opening_hours.dart';
import 'package:shift_planner/features/schedule/domain/entities/absence.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/rules/rules_engine.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';
import 'package:shift_planner/features/schedule/presentation/week_grid.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/week_timeline.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

/// Monday 14 December 2026.
final _monday = DateTime(2026, 12, 14);

@widgetbook.UseCase(name: 'A planned week', type: WeekTimeline)
Widget buildWeekTimelineWeek(BuildContext context) {
  final width = context.knobs.double.slider(
    label: 'Window width',
    initialValue: 1200,
    min: 600,
    max: 1600,
  );

  return SizedBox(
    width: width,
    height: 640,
    child: WeekTimeline(
      grid: _sampleGrid(),
      onShiftTap: (_) {},
      onAddShift: (_, _) {},
    ),
  );
}

/// The demo week, run through the real builder and the real rules, so the
/// gaps and warnings are the ones the app would show.
WeekGrid _sampleGrid() {
  final context = ScheduleContext(
    weekStart: _monday,
    locations: {for (final location in _locations) location.id: location},
    people: {for (final person in _people) person.id: person},
    openingHours: _openingHours,
    shifts: _shifts,
    absences: [
      Absence(
        id: 'a-eva',
        personId: 'eva',
        start: _at(2, 0),
        end: _at(3, 0),
        type: AbsenceType.exam,
      ),
    ],
  );
  final violations = const RulesEngine.standard().checkWeek(context);
  return buildWeekGrid(context, violations);
}

const _locations = [
  Location(
    id: 'gent',
    name: 'Gent',
    type: LocationType.shop,
    color: LocationColor.blue,
    personInChargeId: 'tom',
  ),
  Location(
    id: 'melle',
    name: 'Melle',
    type: LocationType.shop,
    color: LocationColor.green,
    personInChargeId: 'jonas',
  ),
  Location(
    id: 'destelbergen',
    name: 'Destelbergen',
    type: LocationType.shop,
    color: LocationColor.purple,
    personInChargeId: 'noor',
  ),
  Location(
    id: 'bakehouse',
    name: 'Bakehouse',
    type: LocationType.bakehouse,
    color: LocationColor.amber,
    personInChargeId: 'pieter',
  ),
];

Person _person(
  String id,
  String name,
  JobFunction job,
  String home,
  double hours, {
  bool isStudent = false,
}) {
  final [first, last] = name.split(' ');
  return Person(
    id: id,
    firstName: first,
    lastName: last,
    jobFunction: job,
    contractHours: hours,
    homeLocationId: home,
    isStudent: isStudent,
  );
}

final List<Person> _people = [
  _person('tom', 'Tom Peeters', JobFunction.seller, 'gent', 38),
  _person('lien', 'Lien Maes', JobFunction.seller, 'gent', 16, isStudent: true),
  _person('jonas', 'Jonas Smet', JobFunction.seller, 'melle', 38),
  _person('eva', 'Eva Janssens', JobFunction.seller, 'melle', 24),
  _person('noor', 'Noor Vermeulen', JobFunction.seller, 'destelbergen', 38),
  _person('pieter', 'Pieter Willems', JobFunction.baker, 'bakehouse', 38),
  _person('bram', 'Bram Jacobs', JobFunction.baker, 'bakehouse', 30),
];

/// Shops: Tuesday to Sunday. Bakehouse: Monday to Saturday.
final List<OpeningHours> _openingHours = [
  for (final shop in ['gent', 'melle', 'destelbergen'])
    for (var weekday = DateTime.tuesday; weekday <= DateTime.sunday; weekday++)
      OpeningHours(
        locationId: shop,
        weekday: weekday,
        opensAt: const Duration(hours: 7),
        closesAt: const Duration(hours: 18),
      ),
  for (var weekday = DateTime.monday; weekday <= DateTime.saturday; weekday++)
    OpeningHours(
      locationId: 'bakehouse',
      weekday: weekday,
      opensAt: const Duration(hours: 3),
      closesAt: const Duration(hours: 21),
    ),
];

/// [hour] o'clock, [day] days after [_monday].
DateTime _at(int day, int hour) =>
    DateTime(_monday.year, _monday.month, _monday.day + day, hour);

Shift _shift(String person, String location, int day, int from, int to) =>
    Shift(
      id: 's-$person-$day',
      personId: person,
      locationId: location,
      start: _at(day, from),
      end: _at(day, to),
    );

/// Every shop is covered except Destelbergen on Thursday, and Lien works a
/// weekday: the two warnings the timeline should show.
final List<Shift> _shifts = [
  for (final day in [1, 2, 3, 4]) _shift('tom', 'gent', day, 7, 15),
  _shift('tom', 'gent', 6, 7, 13),
  _shift('lien', 'gent', 2, 14, 18),
  _shift('lien', 'gent', 5, 10, 18),
  for (final day in [1, 2, 3, 4]) _shift('jonas', 'melle', day, 7, 15),
  _shift('jonas', 'melle', 6, 7, 13),
  _shift('eva', 'melle', 5, 7, 15),
  for (final day in [1, 2, 4, 5]) _shift('noor', 'destelbergen', day, 7, 15),
  _shift('noor', 'destelbergen', 6, 7, 13),
  for (final day in [0, 1, 2, 3]) _shift('pieter', 'bakehouse', day, 3, 11),
  for (final day in [4, 5]) _shift('bram', 'bakehouse', day, 3, 11),
];
