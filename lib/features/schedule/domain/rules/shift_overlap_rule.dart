import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';
import 'package:shift_planner/features/schedule/domain/rules/violation_detail.dart';

final class ShiftOverlapRule implements ShiftRule {
  const new();

  @override
  RuleViolation? check(Shift shift, ScheduleContext context) {
    final overlappingShift = context
        .shiftsOfSamePerson(shift)
        .where(shift.overlaps)
        .firstOrNull;
    if (overlappingShift == null) return null;

    return RuleViolation(
      rule: RuleId.overlap,
      severity: Severity.block,
      shiftId: shift.id,
      personId: shift.personId,
      detail: ConflictingShift(overlappingShift),
    );
  }
}
