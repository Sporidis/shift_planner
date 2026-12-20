import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';
import 'package:shift_planner/features/schedule/domain/rules/violation_detail.dart';

/// Blocks a shift that brings its person over [maxPerDay] of work on one
/// day, counting all their shifts that start that day, at any location.
///
/// A single shift that is too long is the ShiftLengthRule's job, so a shift
/// with nothing else that day is left to that rule.
final class WorkingDayRule implements ShiftRule {
  const new();

  static const maxPerDay = Duration(hours: 10);

  @override
  RuleViolation? check(Shift shift, ScheduleContext context) {
    final sameDayShifts = context
        .shiftsOfSamePerson(shift)
        .where((existingShift) => existingShift.day == shift.day)
        .toList();
    if (sameDayShifts.isEmpty) return null;

    final workedThatDay = timeWorked([shift, ...sameDayShifts]);
    if (workedThatDay <= maxPerDay) return null;

    return RuleViolation(
      rule: RuleId.workingDay,
      severity: Severity.block,
      shiftId: shift.id,
      personId: shift.personId,
      detail: TimeLimit(actual: workedThatDay, limit: maxPerDay),
    );
  }

  /// The time covered by [shifts], counting time where they overlap once.
  ///
  /// So an overlap, which the ShiftOverlapRule already blocks, does not
  /// also look like a long day.
  static Duration timeWorked(Iterable<Shift> shifts) {
    final byStart = shifts.toList()
      ..sort((first, second) => first.start.compareTo(second.start));

    var total = Duration.zero;
    DateTime? coveredUntil;
    for (final shift in byStart) {
      // Time before coveredUntil was already counted with an earlier shift.
      final countFrom =
          coveredUntil != null && coveredUntil.isAfter(shift.start)
          ? coveredUntil
          : shift.start;
      if (shift.end.isAfter(countFrom)) {
        total += shift.end.difference(countFrom);
        coveredUntil = shift.end;
      }
    }
    return total;
  }
}
