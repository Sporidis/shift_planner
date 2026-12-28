import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';
import 'package:shift_planner/features/schedule/domain/rules/shift_length_rule.dart';
import 'package:shift_planner/features/schedule/domain/rules/violation_detail.dart';

void main() {
  const rule = ShiftLengthRule();
  const context = ScheduleContext();

  Shift shiftOf(Duration length) {
    final start = DateTime(2026, 12, 7, 6);
    return Shift(
      id: 's1',
      personId: 'p1',
      locationId: 'loc1',
      start: start,
      end: start.add(length),
    );
  }

  test('blocks a shift shorter than 3 hours', () {
    final violation = rule.check(
      shiftOf(const Duration(hours: 2, minutes: 59)),
      context,
    );

    expect(violation?.rule, RuleId.shiftLength);
    expect(violation?.severity, Severity.block);
    expect(violation?.shiftId, 's1');
  });

  test('allows exactly 3 hours', () {
    expect(rule.check(shiftOf(const Duration(hours: 3)), context), isNull);
  });

  test('allows exactly 10 hours', () {
    expect(rule.check(shiftOf(const Duration(hours: 10)), context), isNull);
  });

  test('blocks a shift longer than 10 hours', () {
    final violation = rule.check(
      shiftOf(const Duration(hours: 10, minutes: 1)),
      context,
    );
    expect(violation?.rule, RuleId.shiftLength);
    expect(violation?.severity, Severity.block);
  });

  test('says how long a short shift is, against the minimum', () {
    final violation = rule.check(shiftOf(const Duration(hours: 2)), context);

    expect(
      violation?.detail,
      isA<TimeLimit>()
          .having((detail) => detail.actual, 'actual', const Duration(hours: 2))
          .having((detail) => detail.limit, 'limit', ShiftLengthRule.minLength),
    );
  });

  test('says how long a long shift is, against the maximum', () {
    final violation = rule.check(shiftOf(const Duration(hours: 11)), context);

    expect(
      violation?.detail,
      isA<TimeLimit>()
          .having(
            (detail) => detail.actual,
            'actual',
            const Duration(hours: 11),
          )
          .having((detail) => detail.limit, 'limit', ShiftLengthRule.maxLength),
    );
  });
}
