import 'package:shift_planner/features/schedule/domain/entities/rules/rule.dart';
import 'package:shift_planner/features/schedule/domain/entities/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/entities/schedule_context.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';

/// Warns when a person has less than 11 hours of rest between two shifts.
///
/// Only a warning: it is the bakery's own agreement, and a sick-day
/// replacement must be able to break it.
final class RestTimeRule implements ShiftRule {
  const new();

  static const minRest = Duration(hours: 11);

  @override
  RuleViolation? check(Shift shift, ScheduleContext context) {
    final hasTooLittleRest = context.otherShiftsOf(shift).any((other) {
      // Overlap is the OverlapRule's job; don't report it twice.
      if (shift.overlaps(other)) return false;

      final gap = other.start.isAfter(shift.start)
          ? other.start.difference(shift.end)
          : shift.start.difference(other.end);
      return gap < minRest;
    });
    if (!hasTooLittleRest) return null;

    return RuleViolation(
      rule: RuleId.restTime,
      severity: Severity.warn,
      shiftId: shift.id,
      personId: shift.personId,
    );
  }
}
