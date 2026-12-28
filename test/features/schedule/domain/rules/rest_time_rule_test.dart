import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/rules/rest_time_rule.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';
import 'package:shift_planner/features/schedule/domain/rules/violation_detail.dart';

void main() {
  const rule = RestTimeRule();

  /// A shift of [personId] on [day] Dec 2026 from [from] to [to] (hours).
  Shift createShift({
    required int day,
    required int from,
    required int to,
    String id = 's1',
    String personId = 'p1',
    String locationId = 'l1',
  }) {
    return Shift(
      id: id,
      personId: personId,
      locationId: locationId,
      start: DateTime(2026, 12, day, from),
      end: DateTime(2026, 12, day, to),
    );
  }

  test(
    'warns when the next shift starts less than 11 hours after this one ends',
    () {
      final firstShift = createShift(day: 1, from: 8, to: 16);
      final nextShift = createShift(id: 's2', day: 2, from: 2, to: 6);
      final context = ScheduleContext(shifts: [nextShift]);

      final violation = rule.check(firstShift, context);

      expect(violation?.rule, RuleId.restTime);
      expect(violation?.severity, Severity.warn);
      expect(violation?.shiftId, 's1');
      expect(violation?.personId, 'p1');
    },
  );

  test('warns when the previous shift ended less than 11 hours before '
      'this one starts', () {
    final previousShift = createShift(day: 1, from: 8, to: 16);
    final currentShift = createShift(id: 's2', day: 2, from: 2, to: 10);
    final context = ScheduleContext(shifts: [previousShift]);

    final violation = rule.check(currentShift, context);

    expect(violation?.rule, RuleId.restTime);
    expect(violation?.severity, Severity.warn);
    expect(violation?.shiftId, 's2');
    expect(violation?.personId, 'p1');
  });

  test('ignores a second shift on the same day: a split day is no rest', () {
    // 06-12 and 14-18: a 2 h break, judged by the WorkingDayRule.
    final morningShift = createShift(day: 1, from: 6, to: 12);
    final afternoonShift = createShift(id: 's2', day: 1, from: 14, to: 18);

    final violation = rule.check(
      afternoonShift,
      ScheduleContext(shifts: [morningShift]),
    );

    expect(violation, isNull);
  });

  test('allows exactly 11 hours of rest', () {
    final firstShift = createShift(day: 1, from: 8, to: 16);
    final nextShift = createShift(id: 's2', day: 2, from: 3, to: 6);
    final context = ScheduleContext(shifts: [nextShift]);

    final violation = rule.check(firstShift, context);

    expect(violation, isNull);
  });

  test('ignores shifts of another person', () {
    final firstShift = createShift(day: 1, from: 8, to: 16);
    final otherPersonShift = createShift(
      id: 's2',
      personId: 'p2',
      day: 1,
      from: 18,
      to: 22,
    );
    final context = ScheduleContext(shifts: [otherPersonShift]);

    final violation = rule.check(firstShift, context);

    expect(violation, isNull);
  });

  test('ignores overlapping shifts', () {
    final firstShift = createShift(day: 1, from: 8, to: 16);
    final overlappingShift = createShift(id: 's2', day: 1, from: 12, to: 20);
    final context = ScheduleContext(shifts: [overlappingShift]);

    final violation = rule.check(firstShift, context);

    expect(violation, isNull);
  });

  test('allows shifts when the person has no other shifts', () {
    final shiftWithoutConflictingShifts = createShift(day: 1, from: 8, to: 16);
    const context = ScheduleContext();

    final violation = rule.check(shiftWithoutConflictingShifts, context);

    expect(violation, isNull);
  });

  test('does not compare a shift with its own old version', () {
    // Sarah moves s1 from 08–16 to 18–22. The old version is still in the
    // schedule; with only 2 h between them, a self-check would warn.
    final oldVersion = createShift(day: 1, from: 8, to: 16);
    final edited = createShift(day: 1, from: 18, to: 22);

    final violation = rule.check(edited, ScheduleContext(shifts: [oldVersion]));

    expect(violation, isNull);
  });

  test('warns at 10 hours 59 minutes of rest', () {
    final thisShift = createShift(day: 1, from: 8, to: 16);
    final nextShift = Shift(
      id: 's2',
      personId: 'p1',
      locationId: 'l1',
      start: DateTime(2026, 12, 2, 2, 59),
      end: DateTime(2026, 12, 2, 8),
    );

    final violation = rule.check(
      thisShift,
      ScheduleContext(shifts: [nextShift]),
    );

    expect(violation?.rule, RuleId.restTime);
  });

  test('checks every other shift of the person, not just the first', () {
    final thisShift = createShift(day: 1, from: 8, to: 16);
    final farAway = createShift(id: 's2', day: 5, from: 8, to: 16);
    final tooClose = createShift(id: 's3', day: 2, from: 2, to: 6);

    final violation = rule.check(
      thisShift,
      ScheduleContext(shifts: [farAway, tooClose]),
    );

    expect(violation?.rule, RuleId.restTime);
  });

  test('names the shift it is too close to', () {
    final thisShift = createShift(day: 1, from: 8, to: 16);
    final nextShift = createShift(id: 's2', day: 2, from: 2, to: 6);

    final violation = rule.check(
      thisShift,
      ScheduleContext(shifts: [nextShift]),
    );

    expect(
      violation?.detail,
      isA<ConflictingShift>().having(
        (detail) => detail.shift,
        'shift',
        nextShift,
      ),
    );
  });

  group('restBetween', () {
    final dayShift = createShift(day: 1, from: 8, to: 16);
    final eveningShift = createShift(id: 's2', day: 1, from: 20, to: 23);

    test('is the time from the end of one shift to the start of the next', () {
      expect(
        RestTimeRule.restBetween(dayShift, eveningShift),
        const Duration(hours: 4),
      );
    });

    test('does not depend on the order of the shifts', () {
      expect(
        RestTimeRule.restBetween(eveningShift, dayShift),
        const Duration(hours: 4),
      );
    });
  });
}
