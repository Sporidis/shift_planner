import 'package:shift_planner/features/schedule/domain/entities/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/entities/schedule_context.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';

/// Judges one shift against the rest of the schedule.
abstract interface class ShiftRule {
  /// Returns the violation, or `null` when the shift is fine.
  RuleViolation? check(Shift shift, ScheduleContext context);
}

/// Judges the schedule as a whole.
abstract interface class WeekRule {
  List<RuleViolation> check(ScheduleContext context);
}
