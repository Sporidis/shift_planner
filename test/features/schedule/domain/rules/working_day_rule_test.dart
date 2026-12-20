import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';
import 'package:shift_planner/features/schedule/domain/rules/violation_detail.dart';
import 'package:shift_planner/features/schedule/domain/rules/working_day_rule.dart';

void main() {
  const rule = WorkingDayRule();

  /// A shift on [day] Dec 2026 from [from] to [to] (hours).
  Shift shift({
    required String id,
    required int from,
    required int to,
    int day = 15,
    String personId = 'tom',
    String locationId = 'gent',
  }) {
    return Shift(
      id: id,
      personId: personId,
      locationId: locationId,
      start: DateTime(2026, 12, day, from),
      end: DateTime(2026, 12, day, to),
    );
  }

  final morningShift = shift(id: 'morning', from: 7, to: 15);

  test('blocks a second shift that makes the day longer than 10 hours', () {
    final afternoonShift = shift(
      id: 'afternoon',
      from: 15,
      to: 18,
      locationId: 'melle',
    );

    final violation = rule.check(
      afternoonShift,
      ScheduleContext(shifts: [morningShift]),
    );

    expect(violation?.rule, RuleId.workingDay);
    expect(violation?.severity, Severity.block);
    expect(violation?.shiftId, 'afternoon');
    expect(violation?.personId, 'tom');
  });

  test('says how long the day is, against the maximum', () {
    final afternoonShift = shift(id: 'afternoon', from: 15, to: 18);

    final violation = rule.check(
      afternoonShift,
      ScheduleContext(shifts: [morningShift]),
    );

    expect(
      violation?.detail,
      isA<TimeLimit>()
          .having(
            (detail) => detail.actual,
            'actual',
            const Duration(hours: 11),
          )
          .having((detail) => detail.limit, 'limit', WorkingDayRule.maxPerDay),
    );
  });

  test('allows exactly 10 hours in one day', () {
    final afternoonShift = shift(id: 'afternoon', from: 15, to: 17);

    expect(
      rule.check(afternoonShift, ScheduleContext(shifts: [morningShift])),
      isNull,
    );
  });

  test('counts a split day: two shifts with a break between them', () {
    final eveningShift = shift(id: 'evening', from: 16, to: 20);

    expect(
      rule.check(eveningShift, ScheduleContext(shifts: [morningShift]))?.rule,
      RuleId.workingDay,
    );
  });

  test('leaves a single long shift to the ShiftLengthRule', () {
    final longShift = shift(id: 'long', from: 6, to: 18);

    expect(rule.check(longShift, const ScheduleContext()), isNull);
  });

  test('ignores shifts on other days', () {
    final nextDayShift = shift(id: 'next-day', from: 7, to: 15, day: 16);

    expect(
      rule.check(nextDayShift, ScheduleContext(shifts: [morningShift])),
      isNull,
    );
  });

  test('ignores shifts of other people', () {
    final colleagueShift = shift(
      id: 'colleague',
      from: 15,
      to: 18,
      personId: 'lien',
    );

    expect(
      rule.check(colleagueShift, ScheduleContext(shifts: [morningShift])),
      isNull,
    );
  });

  test('does not count overlapping time twice', () {
    // 07-15 and 13-17 cover 07-17: 10 hours, not 12.
    final overlappingShift = shift(id: 'overlapping', from: 13, to: 17);

    expect(
      rule.check(overlappingShift, ScheduleContext(shifts: [morningShift])),
      isNull,
    );
  });

  group('timeWorked', () {
    test('adds up shifts with a break between them', () {
      expect(
        WorkingDayRule.timeWorked([
          shift(id: 'morning', from: 7, to: 11),
          shift(id: 'evening', from: 16, to: 20),
        ]),
        const Duration(hours: 8),
      );
    });

    test('counts overlapping time once, in any order', () {
      expect(
        WorkingDayRule.timeWorked([
          shift(id: 'late', from: 10, to: 14),
          shift(id: 'early', from: 8, to: 12),
        ]),
        const Duration(hours: 6),
      );
    });

    test('counts a shift inside another one once', () {
      expect(
        WorkingDayRule.timeWorked([
          shift(id: 'whole-day', from: 7, to: 17),
          shift(id: 'inside', from: 9, to: 12),
        ]),
        const Duration(hours: 10),
      );
    });
  });
}
