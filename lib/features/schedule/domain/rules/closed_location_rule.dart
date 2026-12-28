import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';

/// Warns when a shift is on a day its location is closed: a closure that
/// date (Christmas, say), or no opening hours that weekday (a shop on
/// Monday).
///
/// Only a warning: a closed day can still have work, like stocktaking or a
/// big clean. A location without any opening hours is not judged: when it
/// is open is not known.
final class ClosedLocationRule implements ShiftRule {
  const new();

  @override
  RuleViolation? check(Shift shift, ScheduleContext context) {
    final location = context.locations[shift.locationId];
    if (location == null) return null;

    final day = shift.day;
    if (context.isOpen(location, day)) return null;
    final isClosedThatDate = context.closureOn(location.id, day) != null;
    if (!isClosedThatDate && !context.hasOpeningHours(location.id)) {
      return null;
    }

    return RuleViolation(
      rule: RuleId.closedLocation,
      severity: Severity.warn,
      shiftId: shift.id,
      personId: shift.personId,
      locationId: location.id,
    );
  }
}
