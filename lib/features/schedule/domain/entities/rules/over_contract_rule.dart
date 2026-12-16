import 'package:shift_planner/features/schedule/domain/entities/rules/rule.dart';
import 'package:shift_planner/features/schedule/domain/entities/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/entities/schedule_context.dart';

/// Warns when a person is scheduled for more hours than their contract.
///
/// Only a warning: overtime is allowed, but Sarah wants to see it.
/// Assumes [ScheduleContext.shifts] holds exactly one week.
final class OverContractRule implements WeekRule {
  const new();

  @override
  List<RuleViolation> check(ScheduleContext context) {
    // Step 1: add up the scheduled time per person.
    final scheduled = <String, Duration>{};
    for (final shift in context.shifts) {
      scheduled[shift.personId] =
          (scheduled[shift.personId] ?? Duration.zero) + shift.duration;
    }

    // Step 2: compare each total once with the contract.
    return [
      for (final MapEntry(key: personId, value: total) in scheduled.entries)
        if (context.people[personId] case final person?)
          if (total > _contractOf(person.contractHours))
            RuleViolation(
              rule: RuleId.overContract,
              severity: Severity.warn,
              personId: personId,
            ),
    ];
  }

  Duration _contractOf(double hours) => Duration(minutes: (hours * 60).round());
}
