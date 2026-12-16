import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/features/schedule/domain/entities/absence.dart';
import 'package:shift_planner/features/schedule/domain/entities/rules/absence_rule.dart';
import 'package:shift_planner/features/schedule/domain/entities/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/entities/schedule_context.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';

void main() {
  const rule = AbsenceRule();

  /// A shift of p1 on Mon 7 Dec 2026 from [from] to [to] (hours).
  Shift shift({required int from, required int to}) {
    return Shift(
      id: 's1',
      personId: 'p1',
      locationId: 'loc1',
      start: DateTime(2026, 12, 7, from),
      end: DateTime(2026, 12, 7, to),
    );
  }

  /// An absence on Mon 7 Dec 2026 from [from] to [to] (hours).
  Absence absence({
    required int from,
    required int to,
    String personId = 'p1',
  }) {
    return Absence(
      id: 'a1',
      personId: personId,
      start: DateTime(2026, 12, 7, from),
      end: DateTime(2026, 12, 7, to),
      type: AbsenceType.sick,
    );
  }

  test('warns when the person is absent during the shift', () {
    final violation = rule.check(
      shift(from: 11, to: 13),
      ScheduleContext(absences: [absence(from: 10, to: 12)]),
    );

    expect(violation?.rule, RuleId.duringAbsence);
    expect(violation?.severity, Severity.warn);
    expect(violation?.shiftId, 's1');
  });

  test('allows a shift that starts as the absence ends', () {
    final violation = rule.check(
      shift(from: 12, to: 14),
      ScheduleContext(absences: [absence(from: 10, to: 12)]),
    );

    expect(violation, isNull);
  });

  test('ignores an absence of another person', () {
    final violation = rule.check(
      shift(from: 11, to: 13),
      ScheduleContext(absences: [absence(from: 10, to: 12, personId: 'p2')]),
    );

    expect(violation, isNull);
  });

  test('allows a shift when there are no absences', () {
    final violation = rule.check(
      shift(from: 11, to: 13),
      const ScheduleContext(),
    );

    expect(violation, isNull);
  });

  test('warns for a shift in the middle of a multi-day absence', () {
    final leave = Absence(
      id: 'a1',
      personId: 'p1',
      start: DateTime(2026, 12, 7),
      end: DateTime(2026, 12, 12),
      type: AbsenceType.leave,
    );
    final wednesday = shift(
      from: 8,
      to: 16,
    ).copyWith(start: DateTime(2026, 12, 9, 8), end: DateTime(2026, 12, 9, 16));

    final violation = rule.check(wednesday, ScheduleContext(absences: [leave]));

    expect(violation?.rule, RuleId.duringAbsence);
    expect(violation?.severity, Severity.warn);
  });
}
