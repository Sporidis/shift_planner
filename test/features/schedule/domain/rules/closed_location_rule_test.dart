import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/locations/domain/entities/closure.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';
import 'package:shift_planner/features/locations/domain/entities/opening_hours.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/rules/closed_location_rule.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';

void main() {
  const rule = ClosedLocationRule();

  const gent = Location(
    id: 'gent',
    name: 'Gent',
    type: LocationType.shop,
    color: LocationColor.blue,
  );

  /// Gent's hours: closed on Monday, open Tuesday to Sunday.
  final gentHours = [
    for (var weekday = DateTime.tuesday; weekday <= DateTime.sunday; weekday++)
      OpeningHours(
        locationId: 'gent',
        weekday: weekday,
        opensAt: const Duration(hours: 7),
        closesAt: const Duration(hours: 18),
      ),
  ];

  /// Tom in Gent on [day] of December 2026, 08:00-16:00.
  Shift tomOn(int day) => Shift(
    id: 's-tom',
    personId: 'tom',
    locationId: 'gent',
    start: DateTime(2026, 12, day, 8),
    end: DateTime(2026, 12, day, 16),
  );

  ScheduleContext contextWith({
    List<OpeningHours> hours = const [],
    List<Closure> closures = const [],
  }) => ScheduleContext(
    locations: const {'gent': gent},
    openingHours: hours,
    closures: closures,
  );

  // 14 December 2026 is a Monday, 15 a Tuesday, 25 a Friday.

  test('lets a shift on an open day pass', () {
    expect(rule.check(tomOn(15), contextWith(hours: gentHours)), isNull);
  });

  test('warns about a shift on the weekday the location is closed', () {
    final violation = rule.check(tomOn(14), contextWith(hours: gentHours));

    expect(violation?.rule, RuleId.closedLocation);
    expect(violation?.severity, Severity.warn);
    expect(violation?.shiftId, 's-tom');
    expect(violation?.personId, 'tom');
    expect(violation?.locationId, 'gent');
  });

  test('warns about a shift on a closure, even on an open weekday', () {
    final violation = rule.check(
      tomOn(25),
      contextWith(
        hours: gentHours,
        closures: [
          Closure(
            locationId: 'gent',
            date: DateTime(2026, 12, 25),
            reason: 'Christmas',
          ),
        ],
      ),
    );

    expect(violation?.rule, RuleId.closedLocation);
  });

  test('does not judge a location without any opening hours', () {
    expect(rule.check(tomOn(14), contextWith()), isNull);
  });

  test('still warns about a closure where opening hours are unknown', () {
    final violation = rule.check(
      tomOn(25),
      contextWith(
        closures: [
          Closure(
            locationId: 'gent',
            date: DateTime(2026, 12, 25),
            reason: 'Christmas',
          ),
        ],
      ),
    );

    expect(violation?.rule, RuleId.closedLocation);
  });
}
