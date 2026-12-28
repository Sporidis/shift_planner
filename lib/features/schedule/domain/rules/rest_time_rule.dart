import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';
import 'package:shift_planner/features/schedule/domain/rules/violation_detail.dart';

/// Warns when a person has less than 11 hours of rest between their
/// shifts on different days.
///
/// Only a warning: it is the bakery's own agreement, and a sick-day
/// replacement must be able to break it.
final class RestTimeRule implements ShiftRule {
  const new();

  static const minRest = Duration(hours: 11);

  @override
  RuleViolation? check(Shift shift, ScheduleContext context) {
    final tooCloseShift = context
        .shiftsOfSamePerson(shift)
        .where((existingShift) => _restIsTooShort(shift, existingShift))
        .firstOrNull;
    if (tooCloseShift == null) return null;

    return RuleViolation(
      rule: RuleId.restTime,
      severity: Severity.warn,
      shiftId: shift.id,
      personId: shift.personId,
      detail: ConflictingShift(tooCloseShift),
    );
  }

  /// Whether there is less than [minRest] between the two shifts.
  ///
  /// Only between days: two shifts on the same day are a split day, which
  /// the WorkingDayRule judges. Overlapping shifts are the OverlapRule's
  /// job; they are not reported twice.
  static bool _restIsTooShort(Shift shift, Shift existingShift) =>
      existingShift.day != shift.day &&
      !shift.overlaps(existingShift) &&
      restBetween(shift, existingShift) < minRest;

  /// The time off between two shifts that don't overlap, in either order.
  /// The messages use it too.
  static Duration restBetween(Shift shift, Shift neighbour) {
    final (earlier, later) = shift.start.isBefore(neighbour.start)
        ? (shift, neighbour)
        : (neighbour, shift);
    return later.start.difference(earlier.end);
  }
}
