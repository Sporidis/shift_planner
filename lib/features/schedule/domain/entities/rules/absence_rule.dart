import 'package:shift_planner/features/schedule/domain/entities/rules/rule.dart';
import 'package:shift_planner/features/schedule/domain/entities/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/entities/schedule_context.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';

/// Warns when a person is scheduled while absent (sick, leave, exams).
///
/// Only a warning: absences change (someone recovers early), but usually
/// it is a mistake.
final class AbsenceRule implements ShiftRule {
  const new();

  @override
  RuleViolation? check(Shift shift, ScheduleContext context) {
    final isAbsent = context.absences.any(
      (absence) =>
          absence.personId == shift.personId && absence.overlaps(shift),
    );
    if (!isAbsent) return null;

    return RuleViolation(
      rule: RuleId.duringAbsence,
      severity: Severity.warn,
      shiftId: shift.id,
      personId: shift.personId,
    );
  }
}
