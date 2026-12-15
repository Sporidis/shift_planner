import 'package:shift_planner/features/schedule/domain/entities/rules/rule.dart';
import 'package:shift_planner/features/schedule/domain/entities/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/entities/schedule_context.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';

/// Blocks shifts that are too short or too long.
///
/// Minimum and maximum lengths are defined by [minLength] and [maxLength].
final class ShiftLengthRule implements ShiftRule {
  const new();

  static const minLength = Duration(hours: 3);
  static const maxLength = Duration(hours: 10);

  @override
  RuleViolation? check(Shift shift, ScheduleContext context) {
    final length = shift.duration;
    if (length >= minLength && length <= maxLength) return null;

    return RuleViolation(
      rule: RuleId.shiftLength,
      severity: Severity.block,
      shiftId: shift.id,
      personId: shift.personId,
    );
  }
}
