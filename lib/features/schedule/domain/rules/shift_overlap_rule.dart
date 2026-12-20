import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';

final class ShiftOverlapRule implements ShiftRule {
  const new();

  @override
  RuleViolation? check(Shift shift, ScheduleContext context) {
    final hasOverlap = context.shifts.any((existingShift) {
      if (existingShift.id == shift.id) return false;

      final samePerson = existingShift.personId == shift.personId;
      return samePerson && existingShift.overlaps(shift);
    });

    if (!hasOverlap) return null;

    return RuleViolation(
      rule: RuleId.overlap,
      severity: Severity.block,
      shiftId: shift.id,
      personId: shift.personId,
    );
  }
}
