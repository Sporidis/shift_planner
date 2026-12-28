import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/rules/over_contract_rule.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';
import 'package:shift_planner/features/schedule/domain/rules/violation_detail.dart';

void main() {
  const rule = OverContractRule();

  /// A shift of [personId] on [day] Dec 2026, from [hour], lasting [hours].
  Shift shift({
    required String id,
    required String personId,
    required int hours,
    int day = 7,
    int hour = 8,
  }) {
    final start = DateTime(2026, 12, day, hour);
    return Shift(
      id: id,
      personId: personId,
      locationId: 'loc1',
      start: start,
      end: start.add(Duration(hours: hours)),
    );
  }

  /// Puts [people] and [shifts] in a context, people keyed by id.
  ScheduleContext contextWith({
    required List<Person> people,
    required List<Shift> shifts,
    DateTime? weekStart,
  }) {
    return ScheduleContext(
      shifts: shifts,
      people: {for (final person in people) person.id: person},
      weekStart: weekStart,
    );
  }

  Person createPerson({required String id, required double contractHours}) {
    return Person(
      id: id,
      contractHours: contractHours,
      firstName: 'Test',
      lastName: id,
      jobFunction: JobFunction.baker,
      homeLocationId: 'loc1',
    );
  }

  test('returns nothing when everyone is within their contract', () {
    final context = contextWith(
      people: [
        createPerson(id: 'p1', contractHours: 16),
        createPerson(id: 'p2', contractHours: 8),
      ],
      shifts: [
        shift(id: 's1', personId: 'p1', hours: 8),
        shift(id: 's2', personId: 'p2', hours: 6),
      ],
    );

    expect(rule.check(context), isEmpty);
  });

  test('allows hours exactly equal to the contract', () {
    final context = contextWith(
      people: [createPerson(id: 'p1', contractHours: 16)],
      shifts: [
        shift(id: 's1', personId: 'p1', hours: 8),
        shift(id: 's2', personId: 'p1', hours: 8, day: 8),
      ],
    );

    expect(rule.check(context), isEmpty);
  });

  test('warns when a person is scheduled over their contract', () {
    final context = contextWith(
      people: [createPerson(id: 'p1', contractHours: 16)],
      shifts: [
        shift(id: 's1', personId: 'p1', hours: 8),
        shift(id: 's2', personId: 'p1', hours: 9, day: 8),
      ],
    );

    final violations = rule.check(context);

    expect(violations, hasLength(1));
    expect(violations.single.rule, RuleId.overContract);
    expect(violations.single.severity, Severity.warn);
    expect(violations.single.personId, 'p1');
    expect(violations.single.shiftId, isNull);
    expect(
      violations.single.detail,
      isA<TimeLimit>()
          .having(
            (detail) => detail.actual,
            'actual',
            const Duration(hours: 17),
          )
          .having((detail) => detail.limit, 'limit', const Duration(hours: 16)),
    );
  });

  test('returns one violation per person over their contract', () {
    final context = contextWith(
      people: [
        createPerson(id: 'p1', contractHours: 16),
        createPerson(id: 'p2', contractHours: 8),
      ],
      shifts: [
        shift(id: 's1', personId: 'p1', hours: 8),
        shift(id: 's2', personId: 'p1', hours: 9, day: 8),
        shift(id: 's3', personId: 'p2', hours: 9),
      ],
    );

    final violations = rule.check(context);

    expect(violations, hasLength(2));
    expect(
      violations.map((violation) => violation.personId),
      unorderedEquals(['p1', 'p2']),
    );
  });

  test('counts all shifts of a person in the week', () {
    // Each shift fits the contract on its own; only the total is too much.
    final context = contextWith(
      people: [createPerson(id: 'p1', contractHours: 16)],
      shifts: [
        shift(id: 's1', personId: 'p1', hours: 6),
        shift(id: 's2', personId: 'p1', hours: 6, day: 8),
        shift(id: 's3', personId: 'p1', hours: 6, day: 9),
      ],
    );

    final violations = rule.check(context);

    expect(violations.single.rule, RuleId.overContract);
    expect(violations.single.personId, 'p1');
  });

  test('ignores shifts of unknown people', () {
    final context = contextWith(
      people: [createPerson(id: 'p1', contractHours: 16)],
      shifts: [shift(id: 's1', personId: 'unknown', hours: 9)],
    );

    expect(rule.check(context), isEmpty);
  });

  test('returns nothing for an empty schedule', () {
    expect(rule.check(const ScheduleContext()), isEmpty);
  });
  test('reports a person only once, however far over they are', () {
    final context = contextWith(
      people: [createPerson(id: 'p1', contractHours: 16)],
      shifts: [
        shift(id: 's1', personId: 'p1', hours: 9),
        shift(id: 's2', personId: 'p1', hours: 9, day: 8),
        shift(id: 's3', personId: 'p1', hours: 9, day: 9),
      ],
    );

    expect(rule.check(context), hasLength(1));
  });
  test('counts minutes, not just whole hours', () {
    // 2 × 8 h 30 = 17 h, over a 16 h contract.
    final start = DateTime(2026, 12, 7, 8);
    final context = contextWith(
      people: [createPerson(id: 'p1', contractHours: 16)],
      shifts: [
        Shift(
          id: 's1',
          personId: 'p1',
          locationId: 'loc1',
          start: start,
          end: start.add(const Duration(hours: 8, minutes: 30)),
        ),
        Shift(
          id: 's2',
          personId: 'p1',
          locationId: 'loc1',
          start: start.add(const Duration(days: 1)),
          end: start.add(const Duration(days: 1, hours: 8, minutes: 30)),
        ),
      ],
    );

    expect(rule.check(context), hasLength(1));
  });

  group('with a weekStart', () {
    // Monday 7 Dec 2026, so the week runs until (not including) 14 Dec.
    final monday = DateTime(2026, 12, 7);

    test('ignores shifts before and after the week', () {
      final context = contextWith(
        weekStart: monday,
        people: [createPerson(id: 'p1', contractHours: 8)],
        shifts: [
          shift(id: 'sun', personId: 'p1', hours: 8, day: 6),
          shift(id: 'mon', personId: 'p1', hours: 8),
          shift(id: 'next', personId: 'p1', hours: 8, day: 14),
        ],
      );

      expect(rule.check(context), isEmpty);
    });

    test('still warns for overtime inside the week', () {
      final context = contextWith(
        weekStart: monday,
        people: [createPerson(id: 'p1', contractHours: 8)],
        shifts: [
          shift(id: 's1', personId: 'p1', hours: 8),
          shift(id: 's2', personId: 'p1', hours: 8, day: 8),
        ],
      );

      expect(rule.check(context).single.personId, 'p1');
    });

    test('counts a shift starting exactly at Monday midnight', () {
      final context = contextWith(
        weekStart: monday,
        people: [createPerson(id: 'p1', contractHours: 4)],
        shifts: [shift(id: 's1', personId: 'p1', hours: 8, hour: 0)],
      );

      expect(rule.check(context), hasLength(1));
    });

    test('ignores a shift starting exactly at the next Monday', () {
      final context = contextWith(
        weekStart: monday,
        people: [createPerson(id: 'p1', contractHours: 4)],
        shifts: [shift(id: 's1', personId: 'p1', hours: 8, day: 14, hour: 0)],
      );

      expect(rule.check(context), isEmpty);
    });
  });
}
