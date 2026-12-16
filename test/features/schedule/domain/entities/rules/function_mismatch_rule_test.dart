import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';
import 'package:shift_planner/features/schedule/domain/entities/rules/function_mismatch_rule.dart';
import 'package:shift_planner/features/schedule/domain/entities/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/entities/schedule_context.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';

void main() {
  const rule = FunctionMismatchRule();

  // Always p1 at loc1: only who p1 is and what loc1 is change per test.
  final shift = Shift(
    id: 's1',
    personId: 'p1',
    locationId: 'loc1',
    start: DateTime(2026, 12, 7, 6),
    end: DateTime(2026, 12, 7, 14),
  );

  /// p1, with the given [jobFunction].
  Person createPerson({required JobFunction jobFunction}) {
    return Person(
      id: 'p1',
      firstName: 'Lien',
      lastName: 'Maes',
      jobFunction: jobFunction,
      contractHours: 16,
      homeLocationId: 'loc1',
    );
  }

  /// loc1, of the given [type].
  Location createLocation({required LocationType type}) {
    return Location(
      id: 'loc1',
      name: 'Test location',
      type: type,
      color: LocationColor.amber,
    );
  }

  ScheduleContext contextWith(Person person, Location location) =>
      ScheduleContext(
        people: {person.id: person},
        locations: {location.id: location},
      );

  test('allows a baker in the bakehouse', () {
    final context = contextWith(
      createPerson(jobFunction: JobFunction.baker),
      createLocation(type: LocationType.bakehouse),
    );

    expect(rule.check(shift, context), isNull);
  });

  test('allows a seller in a shop', () {
    final context = contextWith(
      createPerson(jobFunction: JobFunction.seller),
      createLocation(type: LocationType.shop),
    );

    expect(rule.check(shift, context), isNull);
  });

  test('warns when a baker works in a shop', () {
    final context = contextWith(
      createPerson(jobFunction: JobFunction.baker),
      createLocation(type: LocationType.shop),
    );

    final violation = rule.check(shift, context);

    expect(violation?.rule, RuleId.functionMismatch);
    expect(violation?.severity, Severity.warn);
    expect(violation?.shiftId, 's1');
    expect(violation?.personId, 'p1');
  });

  test('warns when a seller works in the bakehouse', () {
    final context = contextWith(
      createPerson(jobFunction: JobFunction.seller),
      createLocation(type: LocationType.bakehouse),
    );

    final violation = rule.check(shift, context);

    expect(violation?.rule, RuleId.functionMismatch);
  });

  test('ignores a shift of an unknown person', () {
    final context = ScheduleContext(
      locations: {'loc1': createLocation(type: LocationType.shop)},
    );

    expect(rule.check(shift, context), isNull);
  });

  test('ignores a shift at an unknown location', () {
    final context = ScheduleContext(
      people: {'p1': createPerson(jobFunction: JobFunction.baker)},
    );

    expect(rule.check(shift, context), isNull);
  });
}
