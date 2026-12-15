import 'package:shift_planner/features/schedule/domain/entities/rules/rule.dart';
import 'package:shift_planner/features/schedule/domain/entities/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/entities/schedule_context.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';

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

    return const RuleViolation(
      rule: RuleId.overlap,
      severity: Severity.block,
    );
  }
}
