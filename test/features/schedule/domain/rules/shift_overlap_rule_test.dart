import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';
import 'package:shift_planner/features/schedule/domain/rules/shift_overlap_rule.dart';
import 'package:shift_planner/features/schedule/domain/rules/violation_detail.dart';

void main() {
  const rule = ShiftOverlapRule();

  /// A shift on Mon 7 Dec 2026 from [from] to [to] (hours).
  Shift shift({
    required int from,
    required int to,
    String id = 's1',
    String personId = 'p1',
    String locationId = 'loc1',
  }) {
    return Shift(
      id: id,
      personId: personId,
      locationId: locationId,
      start: DateTime(2026, 12, 7, from),
      end: DateTime(2026, 12, 7, to),
    );
  }

  test('blocks overlapping shifts of the same person', () {
    final existingShift = shift(from: 8, to: 16);
    final candidateShift = shift(from: 12, to: 20, id: 's2');
    final context = ScheduleContext(shifts: [existingShift]);

    final violation = rule.check(candidateShift, context);
    expect(violation?.rule, RuleId.overlap);
    expect(violation?.severity, Severity.block);
  });

  test('says which shift and person it is about', () {
    final context = ScheduleContext(shifts: [shift(from: 8, to: 16)]);

    final violation = rule.check(shift(from: 12, to: 20, id: 's2'), context);

    expect(violation?.shiftId, 's2');
    expect(violation?.personId, 'p1');
  });

  test('names the shift it overlaps', () {
    final existingShift = shift(from: 8, to: 16);
    final context = ScheduleContext(shifts: [existingShift]);

    final violation = rule.check(shift(from: 12, to: 20, id: 's2'), context);

    expect(
      violation?.detail,
      isA<ConflictingShift>().having(
        (detail) => detail.shift,
        'shift',
        existingShift,
      ),
    );
  });

  test('blocks overlapping shifts of the same person at another location', () {
    final existingShift = shift(from: 8, to: 16);
    final candidateShift = shift(
      from: 12,
      to: 20,
      id: 's2',
      locationId: 'loc2',
    );
    final context = ScheduleContext(shifts: [existingShift]);

    expect(rule.check(candidateShift, context)?.rule, RuleId.overlap);
  });

  test('allows touching shifts of another person', () {
    final shift1 = shift(from: 8, to: 16);
    final shift2 = shift(from: 16, to: 20, id: 's2', personId: 'p2');
    final context = ScheduleContext(shifts: [shift1]);
    expect(rule.check(shift2, context), isNull);
  });

  test('allows overlapping shifts with another person', () {
    final shift1 = shift(from: 8, to: 16);
    final shift2 = shift(from: 12, to: 20, id: 's2', personId: 'p2');
    final context = ScheduleContext(shifts: [shift1]);
    expect(rule.check(shift2, context), isNull);
  });

  test('editing a shift does not trigger overlap with itself', () {
    final existingShift = shift(from: 8, to: 16);
    final context = ScheduleContext(shifts: [existingShift]);
    expect(rule.check(existingShift, context), isNull);
  });
}
