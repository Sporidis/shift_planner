import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';
import 'package:shift_planner/features/schedule/domain/rules/violation_detail.dart';

/// Blocks shifts while the person is absent (sick, leave, exams).
///
/// A block, not a warning: planning someone during their absence is always
/// a mistake. When someone recovers early, shorten the absence first.
final class AbsenceRule implements ShiftRule {
  const new();

  @override
  RuleViolation? check(Shift shift, ScheduleContext context) {
    final overlappingAbsence = context.absences
        .where(
          (absence) =>
              absence.personId == shift.personId && absence.overlaps(shift),
        )
        .firstOrNull;
    if (overlappingAbsence == null) return null;

    return RuleViolation(
      rule: RuleId.duringAbsence,
      severity: Severity.block,
      shiftId: shift.id,
      personId: shift.personId,
      detail: DuringAbsence(overlappingAbsence),
    );
  }
}
