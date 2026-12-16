import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';
import 'package:shift_planner/features/schedule/domain/entities/rules/rule.dart';
import 'package:shift_planner/features/schedule/domain/entities/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/entities/schedule_context.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';

/// Warns when someone works outside their function: a baker in a shop or
/// a seller in the bakehouse.
///
/// Only a warning: helping out when it is busy must stay possible.
final class FunctionMismatchRule implements ShiftRule {
  const new();

  @override
  RuleViolation? check(Shift shift, ScheduleContext context) {
    final person = context.people[shift.personId];
    final location = context.locations[shift.locationId];
    if (person == null || location == null) return null;

    final isRightPlace = switch (person.jobFunction) {
      JobFunction.baker => location.type == LocationType.bakehouse,
      JobFunction.seller => location.isShop,
    };
    if (isRightPlace) return null;

    return RuleViolation(
      rule: RuleId.functionMismatch,
      severity: Severity.warn,
      shiftId: shift.id,
      personId: person.id,
    );
  }
}
