import 'package:shift_planner/features/schedule/domain/entities/rules/rule.dart';
import 'package:shift_planner/features/schedule/domain/entities/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/entities/schedule_context.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';

/// Warns when a student is scheduled on a weekday (Monday to Friday).
///
/// Only a warning: exceptions exist, such as school holidays.
/// A shift belongs to the day it starts on, so Friday 22:00 counts.
final class StudentWeekdayRule implements ShiftRule {
  const new();

  @override
  RuleViolation? check(Shift shift, ScheduleContext context) {
    final person = context.people[shift.personId];
    if (person == null || !person.isStudent) return null;

    final isWeekend = shift.start.weekday >= DateTime.saturday;
    if (isWeekend) return null;

    return RuleViolation(
      rule: RuleId.studentWeekday,
      severity: Severity.warn,
      shiftId: shift.id,
      personId: shift.personId,
    );
  }
}
